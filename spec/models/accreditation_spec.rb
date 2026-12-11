require "rails_helper"

RSpec.describe Accreditation, type: :model do
  let(:accreditation) { create(:accreditation) }
  subject { accreditation }

  it { is_expected.to be_audited }

  describe "associations" do
    it { is_expected.to belong_to(:provider) }
  end

  describe "provider accreditation status" do
    it "marks the provider unaccredited when the last current accreditation is discarded" do
      provider = create(:provider, :accredited, with_accreditations: false)
      accreditation = create(:accreditation, :current, provider:)

      expect(provider.reload).to be_accredited

      accreditation.discard!

      expect(provider.reload).to be_unaccredited
    end
  end

  describe "validations" do
    it "is valid with valid attributes" do
      accreditation = build(:accreditation)
      expect(accreditation).to be_valid
    end

    it "requires a number" do
      accreditation = build(:accreditation, number: nil)
      expect(accreditation).not_to be_valid
      expect(accreditation.errors[:number]).to include("Enter an accredited provider number")
    end

    it "requires a start_date" do
      accreditation = build(:accreditation, start_date: nil)
      expect(accreditation).not_to be_valid
      expect(accreditation.errors[:start_date]).to include("Enter accreditation start date")
    end
  end

  describe "scopes" do
    let(:provider) { create(:provider, :unaccredited) }
    let!(:current_accreditation) { create(:accreditation, :current, provider:) }
    let!(:expired_accreditation) { create(:accreditation, :expired, provider:) }
    let!(:future_accreditation) { create(:accreditation, :future, provider:) }

    describe ".current" do
      it "returns only current accreditations" do
        expect(Accreditation.current).to contain_exactly(current_accreditation)
      end

      it "includes accreditations with no end date that have started" do
        indefinite_accreditation = create(:accreditation, :indefinite, provider:)
        expect(Accreditation.current).to include(indefinite_accreditation)
      end
    end

    describe ".historic" do
      it "only returns expired accreditations" do
        expect(Accreditation.historic).to contain_exactly(expired_accreditation)
      end
    end

    describe ".order_by_start_date" do
      it "orders accreditations by start date" do
        accreditations = Accreditation.order_by_start_date
        expect(accreditations.first).to eq(expired_accreditation)
        expect(accreditations.last).to eq(future_accreditation)
      end

      it "breaks start-date ties by creation order" do
        first = create(:accreditation, :current, provider: provider, start_date: 3.months.ago, number: "1001")
        second = create(:accreditation, :current, provider: provider, start_date: 3.months.ago, number: "1002")

        expect(Accreditation.order_by_start_date.where(start_date: first.start_date)).to eq([first, second])
      end
    end
  end
end
