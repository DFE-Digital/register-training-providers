require "rails_helper"

RSpec.describe Accreditations::EndDateForm, type: :model do
  let(:start_date) { Date.new(2026, 1, 1) }

  it "is valid when the end date is the same as or after the start date" do
    form = described_class.new(
      start_date: start_date,
      end_date_day: 1,
      end_date_month: 1,
      end_date_year: 2026
    )

    expect(form).to be_valid
  end

  it "rejects an end date before the start date" do
    form = described_class.new(
      start_date: start_date,
      end_date_day: 31,
      end_date_month: 12,
      end_date_year: 2025
    )

    expect(form).not_to be_valid
    expect(form.errors[:end_date]).to include("The accreditation end date must be the same as or after 1 January 2026 when the accreditation starts")
  end

  it "rejects an invalid end date" do
    form = described_class.new(
      start_date: start_date,
      end_date_day: 31,
      end_date_month: 2,
      end_date_year: 2026
    )

    expect(form).not_to be_valid
    expect(form.errors[:end_date]).to include("Accreditation end date must be a real date")
  end
end
