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

  describe "#can_be_ended?" do
    let(:provider) { create(:provider, :unaccredited) }
    let(:current_accreditation) { create(:accreditation, :current, end_date: 1.day.from_now, provider: provider) }
    let(:indefinite_accreditation) { create(:accreditation, :indefinite, provider:) }
    let(:expired_accreditation) { create(:accreditation, :expired, provider:) }
    let(:future_accreditation) { create(:accreditation, :future, start_date: 1.day.from_now, provider: provider) }
    let(:future_indefinite_accreditation) { create(:accreditation, start_date: 1.day.from_now, end_date: nil, provider: provider) }

    context "today" do
      it "should be true for current accreditation" do
        expect(current_accreditation.can_be_ended?).to be true
      end

      it "should be true for indefinite accreditation that has already started" do
        expect(indefinite_accreditation.can_be_ended?).to be true
      end

      it "should be false for expired accreditation" do
        expect(expired_accreditation.can_be_ended?).to be false
      end

      it "should be false for future accreditation" do
        expect(future_accreditation.can_be_ended?).to be false
      end

      it "should be false for future indefinite accreditation" do
        expect(future_indefinite_accreditation.can_be_ended?).to be false
      end
    end

    context "after the current accreditation has expired and future accreditations have commenced" do
      let(:on) { 2.days.from_now }

      it "should be false for current accreditation" do
        expect(current_accreditation.can_be_ended?(on:)).to be false
      end

      it "should be true for indefinite accreditation that has already started" do
        expect(indefinite_accreditation.can_be_ended?(on:)).to be true
      end

      it "should be false for expired accreditation" do
        expect(expired_accreditation.can_be_ended?(on:)).to be false
      end

      it "should be true for future accreditation" do
        expect(future_accreditation.can_be_ended?(on:)).to be true
      end

      it "should be true for future indefinite accreditation" do
        expect(future_indefinite_accreditation.can_be_ended?(on:)).to be true
      end
    end
  end

  describe "end!" do
    let(:provider) { create(:provider, :unaccredited) }
    let(:accreditation) { create(:accreditation, :current, end_date: 1.year.from_now, provider: provider) }

    context "with no end date provided" do
      it "should update the end date of the accreditation to match the current date" do
        accreditation.end!

        expect(accreditation.end_date).to eq(Time.zone.today.to_date)
      end
    end

    context "with an end date provided" do
      context "that is greater than the start date" do
        it "should update the end date to the provided date" do
          accreditation.end!(on: accreditation.start_date + 1.day)

          expect(accreditation.end_date).to eq(accreditation.start_date + 1.day)
        end
      end

      context "that is less than the start date" do
        it "should not update the end date to the provided date" do
          accreditation.end!(on: accreditation.start_date - 1.day)

          expect(accreditation.end_date).to eq(1.year.from_now.to_date)
        end
      end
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
