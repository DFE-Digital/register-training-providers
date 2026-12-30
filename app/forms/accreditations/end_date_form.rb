module Accreditations
  class EndDateForm
    include ActiveModel::Model
    include ActiveModel::Attributes
    include ActiveModel::Validations::Callbacks
    include GovukDateValidation
    include GovukDateComponents

    attribute :start_date, :date
    has_date_components :end_date

    validates_govuk_date :end_date, required: true, same_or_after: :start_date, human_name: "accreditation end date"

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
  end
end
