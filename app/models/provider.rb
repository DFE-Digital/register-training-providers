# == Schema Information
#
# Table name: providers
#
#  id                    :uuid             not null, primary key
#  accreditation_status  :string           not null
#  archived_at           :datetime
#  code                  :citext           not null
#  discarded_at          :datetime
#  first_active_at       :date
#  inactive_periods      :jsonb            not null
#  legal_name            :string
#  onboarded_at          :date
#  operating_name        :string           not null
#  provider_type         :string           not null
#  searchable            :tsvector
#  seed_data_notes       :jsonb            not null
#  seed_data_with_issues :boolean          default(FALSE), not null
#  ukprn                 :string(8)        not null
#  urn                   :string(6)
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  rotp_id               :citext           not null
#
# Indexes
#
#  index_providers_on_accreditation_status  (accreditation_status)
#  index_providers_on_archived_at           (archived_at)
#  index_providers_on_code                  (code) UNIQUE
#  index_providers_on_discarded_at          (discarded_at)
#  index_providers_on_first_active_at       (first_active_at)
#  index_providers_on_legal_name            (legal_name)
#  index_providers_on_onboarded_at          (onboarded_at)
#  index_providers_on_provider_type         (provider_type)
#  index_providers_on_rotp_id               (rotp_id) UNIQUE
#  index_providers_on_searchable            (searchable) USING gin
#  index_providers_on_ukprn                 (ukprn)
#  index_providers_on_urn                   (urn)
#
class Provider < ApplicationRecord
  self.implicit_order_column = :created_at
  include PgSearch::Model
  include Discard::Model

  include SaveAsTemporary

  has_many :temporary_records, foreign_key: :created_by, dependent: :destroy
  has_many :accreditations, dependent: :destroy
  has_many :addresses, dependent: :destroy
  has_many :contacts, dependent: :destroy
  has_many :accredited_provider_partnerships, class_name: "Partnership", dependent: :destroy
  has_many :accrediting_provider_partnerships, class_name: "Partnership", foreign_key: :accredited_provider_id,
                                               dependent: :destroy

  has_many :provider_academic_years, dependent: :destroy
  has_many :academic_years, through: :provider_academic_years
  has_many :provider_changes, inverse_of: :provider, dependent: :destroy

  audited except: [:searchable, :seed_data_notes, :seed_data_with_issues]
  has_associated_audits

  include ProviderTypeEnum
  include ProviderStatusEnum
  include AccreditationStatusEnum

  scope :order_by_operating_name, -> { order(:operating_name) }
  scope :for_active_academic_years, ->(years) {
    years = Array(years)
    return none if years.empty?

    where(id: all.select { |p|
      years.any? { |y| p.active_in_academic_year?(AcademicYear.for_year(y)) }
    }.map(&:id))
  }
  scope :inactive, -> { where("inactive_periods @> ?", [{ end_date: nil }].to_json) }

  scope :archived, -> { where.not(archived_at: nil) }

  def active_in_academic_year?(academic_year)
    ay_start = academic_year.duration.begin
    ay_end = academic_year.duration.end

    return false if archived_as_of?(ay_start)
    return false if first_active_at.nil?
    return false if first_active_at > ay_end

    inactive_periods.none? do |period|
      inactive_start = Date.parse(period["start_date"])
      inactive_end   = period["end_date"].present? ? Date.parse(period["end_date"]) : Date.current
      (inactive_start <= ay_end) && (inactive_end >= ay_start)
    end
  end

  validates :rotp_id, uniqueness: true, presence: true, unless: :without_rotp_id?
  validate :rotp_id_immutable, on: :update

  validates :provider_type, presence: true, provider_type: true

  include AccreditationStatusValidator

  validates :operating_name, presence: true
  validates :ukprn, presence: true, format: { with: /\A[0-9]{8}\z/ }, length: { is: 8 }
  validates :urn, format: { with: /\A[0-9]{5,6}\z/ },
                  if: -> { urn.present? }
  validates :urn, length: { in: 5..6 },
                  if: -> { urn.present? && errors[:urn].empty? }
  validates :code, presence: true, uniqueness: true, format: { with: /\A[A-Z0-9]{3}\z/i }, length: { is: 3 }

  after_initialize :set_default_academic_year, if: :new_record?
  before_validation :normalise_blank_urn
  before_save :upcase_code
  before_save :update_searchable

  pg_search_scope :search,
                  against: %i[operating_name urn ukprn legal_name code],
                  using: {
                    tsearch: {
                      prefix: true,
                      tsvector_column: "searchable",
                    },
                  }

  def upcase_code
    self.code = code.upcase
  end

  def normalise_blank_urn
    self.urn = urn.to_s.strip.presence
  end

  def close_open_inactive_periods(ending_on:)
    self.inactive_periods = inactive_periods.map { |period| close_inactive_period(period, ending_on:) }
  end

  def archive!(archived_at: Time.zone.now.utc)
    ActiveRecord::Base.transaction do
      fail_pending_changes("Provider was archived before the change took effect")

      self.archived_at = archived_at
      save!(validate: false)
    end
  end

  def archived?
    archived_at.present?
  end

  def not_archived?
    !archived?
  end

  def restore!
    self.archived_at = nil
    save!(validate: false)
  end

  def current_accreditations
    accreditations.kept.current.order_by_start_date
  end

  def current_accreditation
    current_accreditations.last
  end

  def has_current_accreditations?
    current_accreditations.exists?
  end

  def sync_accreditation_status!
    new_status = has_current_accreditations? ? "accredited" : "unaccredited"

    update_columns(accreditation_status: new_status) if accreditation_status != new_status
  end

  def partnerships
    accrediting_provider_partnerships.or(accredited_provider_partnerships)
  end

  def active_academic_years
    @active_academic_years ||= inactive_periods.reduce(academic_years_before_archive) do |academic_years, period|
      academic_years_excluding(academic_years, period)
    end
  end

  def inactive?
    return false unless inactive_periods.any?

    inactive_periods.any? { |ip| ip if ip["end_date"].nil? }
  end

  def current_inactive_period
    return nil if inactive_periods.select { |ip| ip if ip["end_date"].nil? }.blank?

    inactive_periods.find { |ip| ip if ip["end_date"].nil? }
  end

  def currently_accredited?
    accreditations.current.any?
  end

private

  def archived_as_of?(date)
    archived? && archived_at.to_date <= date
  end

  def close_inactive_period(period, ending_on:)
    return period if period["end_date"].present?

    period.merge("end_date" => [ending_on.to_date - 1.day, period["start_date"].to_date].max)
  end

  def fail_pending_changes(message)
    provider_changes.pending.find_each do |change|
      change.update!(
        status: :failed,
        error_message: message,
        processed_at: Time.current
      )
    end
  end

  def academic_years_before_archive
    return operational_academic_years unless archived?

    operational_academic_years.where("lower(duration) < ?", archived_at.to_date)
  end

  def academic_years_excluding(academic_years, period)
    end_date = period["end_date"].presence&.to_date

    if end_date.blank?
      return academic_years
        .where.not("duration @> ?::date", period["start_date"])
        .where.not("upper(duration) >= ?", period["start_date"])
    end

    start_date = period["start_date"].to_date
    return academic_years if end_date < start_date

    academic_years.where.not(
      "duration && daterange(?, ?, '[]')",
      start_date,
      end_date
    )
  end

  def operational_academic_years
    @operational_academic_years = if first_active_at <= Time.zone.today
                                    AcademicYear.where("duration && daterange(?, ?, '[]')", first_active_at,
                                                       Time.zone.today)
                                  else
                                    AcademicYear.none
                                  end
  end

  def update_searchable
    ts_vector_value = [
      operating_name,
      operating_name_normalised,
      urn,
      ukprn,
      legal_name,
      legal_name_normalised,
      code,
    ].join(" ")

    to_tsvector = Arel::Nodes::NamedFunction.new(
      "TO_TSVECTOR", [
        Arel::Nodes::Quoted.new("pg_catalog.simple"),
        Arel::Nodes::Quoted.new(ts_vector_value),
      ]
    )

    self.searchable =
      ActiveRecord::Base
        .connection
        .execute(Arel::SelectManager.new.project(to_tsvector).to_sql)
        .first
        .values
        .first
  end

  def operating_name_normalised
    ReplaceAbbreviation.call(string: StripPunctuation.call(string: operating_name))
  end

  def legal_name_normalised
    ReplaceAbbreviation.call(string: StripPunctuation.call(string: legal_name))
  end

  def set_default_academic_year
    self.academic_years = [AcademicYear.for_year(AcademicYearCalculator.current_academic_year)]
  end

  def without_rotp_id?
    validation_context == :without_rotp_id
  end

  def rotp_id_immutable
    return unless rotp_id_changed? && rotp_id_was.present?

    errors.add(:rotp_id, "cannot be changed")
  end
end
