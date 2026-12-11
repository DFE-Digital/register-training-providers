module Accreditations
  class EndDateRequiredForm
    include ActiveModel::Model
    include ActiveModel::Attributes
    include ActiveModel::Validations::Callbacks

    END_DATE_ATTRIBUTES = %i[end_date end_date_day end_date_month end_date_year].freeze

    attribute :end_date_required

    validates :end_date_required, presence: true
    validates :end_date_required, inclusion: ["true", "false"]

    def self.from_accreditation_data(accreditation_data)
      end_date_data = accreditation_data&.with_indifferent_access&.slice(*END_DATE_ATTRIBUTES)
      return new if end_date_data.blank?

      end_date_required = end_date_data.values.any?(&:present?) ? "true" : "false"
      new(end_date_required:)
    end

    def end_date_required?
      end_date_required == "true"
    end
  end
end
