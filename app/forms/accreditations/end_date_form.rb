module Accreditations
  class EndDateForm
    include ActiveModel::Model
    include ActiveModel::Attributes
    include ActiveModel::Validations::Callbacks
    include GovukDateValidation
    include GovukDateComponents

    attribute :start_date, :date
    has_date_components :end_date
    attribute :provider_id, :string

    validates_govuk_date :end_date, required: true, same_or_after: :start_date, human_name: "accreditation end date"

    validate :does_not_overlap_with_other_accreditation, unless: -> { provider_id.blank? }

    def self.model_name
      ActiveModel::Name.new(self, nil, "Accreditation")
    end

    def self.from_end_date(end_date)
      form = new

      new(form.extract_date_components_from(end_date))
    end

    def self.i18n_scope
      :activerecord
    end

    def initialize(attributes = {})
      super
      convert_date_components if end_date.blank?
    end

    def provider
      return Provider.new if provider_id.blank?

      Provider.find(provider_id)
    end

  private

    def does_not_overlap_with_other_accreditation
      accreditations = provider.accreditations.where("start_date <= ? AND (end_date IS NULL OR end_date >= ?)",
                                                     end_date, end_date)

      errors.add(:end_date, "End date must not overlap with other accreditation") if accreditations.any?
    end
  end
end
