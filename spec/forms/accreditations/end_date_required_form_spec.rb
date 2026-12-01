require "rails_helper"

RSpec.describe Accreditations::EndDateRequiredForm do
  describe ".from_accreditation_data" do
    it "does not answer when no end date attributes have been stored" do
      form = described_class.from_accreditation_data({ start_date: Date.current })

      expect(form.end_date_required).to be_nil
    end

    it "infers yes when an end date attribute has a value" do
      form = described_class.from_accreditation_data(end_date: Date.current)

      expect(form.end_date_required).to eq("true")
    end

    it "infers no when end date attributes have been stored with nil values" do
      form = described_class.from_accreditation_data(end_date: nil, end_date_day: nil, end_date_month: nil, end_date_year: nil)

      expect(form.end_date_required).to eq("false")
    end
  end
end
