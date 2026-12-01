require "rails_helper"

RSpec.describe "Editing partnership", type: :feature do
  before do
    given_i_am_an_authenticated_user
  end

  context "when editing an existing partnership" do
    let(:accredited_provider) { create(:provider, :accredited) }
    let(:training_partner) { create(:provider, :hei, :unaccredited, operating_name: "Test Training Partner") }
    let!(:academic_year_current) do
      create(:academic_year, :current)
    end
    let!(:academic_year_next) do
      create(:academic_year, :next)
    end
    let!(:partnership) do
      # Build without default academic cycle from factory callback
      p = create_partnership(
        provider: training_partner,
        accredited_provider: accredited_provider,
        duration: started_partnership_duration(academic_year_current)
      )
      p.academic_years << academic_year_current
      p
    end

    scenario "successfully edits partnership dates and academic years" do
      visit provider_partnerships_path(accredited_provider)

      expect(page).to have_content("Partnerships")
      expect(page).to have_content(training_partner.operating_name)

      click_change_for("Starts")

      expect(page).to have_content("Does the partnership start today?")
      expect(page).to have_content(accredited_provider.operating_name)
      expect(page).not_to have_content("Add partnership")

      fill_in_new_dates
      click_button "Continue"

      choose "No"
      click_button "Continue"

      expect(page).to have_content("Select academic years")

      check display_academic_year(academic_year_current)
      check display_academic_year(academic_year_next)
      click_button "Continue"

      expect(page).to have_content("Check your answers")
      expect(page).to have_content(accredited_provider.operating_name)
      expect(page).to have_content(training_partner.operating_name)

      click_button "Save partnership"

      expect(page).to have_content("Partnership with #{training_partner.operating_name} updated")
      expect(page).to have_current_path(provider_partnerships_path(accredited_provider))

      partnership.reload
      expect(partnership.academic_years).to include(academic_year_current, academic_year_next)
    end

    scenario "can change dates from check your answers page" do
      visit provider_partnerships_path(accredited_provider)

      click_change_for("Starts")

      fill_in_new_dates
      click_button "Continue"

      choose "No"
      click_button "Continue"

      check display_academic_year(academic_year_current)
      click_button "Continue"

      expect(page).to have_content("Check your answers")

      click_change_for("Starts")

      expect(page).to have_content("Does the partnership start today?")
      within_fieldset("What is the partnership start date?") do
        expect(find_field("Day").value).to eq("15")
      end

      fill_in_different_dates
      click_button "Continue"

      choose "No"
      click_button "Continue"

      expect(page).to have_content("Select academic years")

      check display_academic_year(academic_year_current)
      click_button "Continue"

      expect(page).to have_content("Check your answers")

      click_button "Save partnership"

      expect(page).to have_content("Partnership with #{training_partner.operating_name} updated")
    end

    scenario "partner cannot be changed in edit flow" do
      visit provider_partnerships_path(accredited_provider)

      click_change_for("Starts")

      fill_in_new_dates
      click_button "Continue"

      choose "No"
      click_button "Continue"

      check display_academic_year(academic_year_current)
      click_button "Continue"

      expect(page).to have_content("Check your answers")
      expect(page).not_to have_link("Change", href: /find/)

      within("dd", text: accredited_provider.operating_name) do
        expect(page).not_to have_link("Change")
      end
    end

    scenario "clicking back from dates page returns to check page when coming via change link" do
      visit provider_partnerships_path(accredited_provider)

      click_change_for("Starts")

      fill_in_new_dates
      click_button "Continue"

      choose "No"
      click_button "Continue"

      check display_academic_year(academic_year_current)
      click_button "Continue"

      expect(page).to have_content("Check your answers")

      click_change_for("Starts")

      expect(page).to have_content("Does the partnership start today?")

      click_link "Back"

      expect(page).to have_content("Check your answers")
    end

    scenario "clicking back from academic years page returns to check page when coming via change link" do
      visit provider_partnerships_path(accredited_provider)

      click_change_for("Starts")

      fill_in_new_dates
      click_button "Continue"

      choose "No"
      click_button "Continue"

      check display_academic_year(academic_year_current)
      click_button "Continue"

      expect(page).to have_content("Check your answers")

      click_link "Change academic years"

      expect(page).to have_content("Select academic years")

      click_link "Back"

      expect(page).to have_content("Check your answers")
    end
  end

  context "with validation errors" do
    let(:provider) { create(:provider, :accredited) }
    let(:partner) { create(:provider, :hei, :unaccredited) }
    let!(:academic_year) do
      create(:academic_year, :current)
    end
    let!(:partnership) do
      p = create_partnership(
        provider: partner,
        accredited_provider: provider,
        duration: started_partnership_duration(academic_year)
      )
      p.academic_years << academic_year
      p
    end

    scenario "shows error when start date is cleared" do
      visit provider_partnership_edit_step_path(provider_id: provider.id, partnership_id: partnership.id, step: "start-date")

      within_fieldset("What is the partnership start date?") do
        fill_in "Day", with: ""
        fill_in "Month", with: ""
        fill_in "Year", with: ""
      end

      click_button "Continue"

      expect(page).to have_content("Error")
      expect(page).to have_content("Enter date the partnership started")
    end

    scenario "shows error when no academic year selected" do
      visit provider_partnership_edit_step_path(provider_id: provider.id, partnership_id: partnership.id, step: "start-date")

      fill_in_new_dates
      click_button "Continue"

      choose "No"
      click_button "Continue"

      # Uncheck pre-selected academic years
      uncheck display_academic_year(academic_year)

      click_button "Continue"

      expect(page).to have_content("Error")
      expect(page).to have_content("Select at least one academic year")
    end
  end

  context "cancellation flow" do
    let(:provider) { create(:provider, :accredited) }
    let(:partner) { create(:provider, :hei, :unaccredited) }
    let(:current_year) { Date.current.year }
    let!(:academic_year) do
      create(:academic_year, :current)
    end
    let!(:partnership) do
      p = create_partnership(
        provider: partner,
        accredited_provider: provider,
        duration: Date.new(current_year, 1, 1)..
      )
      p.academic_years << academic_year
      p
    end

    scenario "can cancel and return to partnerships list" do
      visit provider_partnership_edit_step_path(provider_id: provider.id, partnership_id: partnership.id, step: "start-date")

      fill_in_new_dates

      click_link "Cancel"

      expect(page).to have_current_path(provider_partnerships_path(provider))
    end
  end

private

  def click_change_for(field)
    within(".govuk-summary-list__row", text: field) { click_link "Change" }
  end

  def fill_in_new_dates
    current_year = AcademicYearCalculator.current_academic_year
    choose "No"
    within_fieldset("What is the partnership start date?") do
      fill_in "Day", with: "15"
      fill_in "Month", with: "8"
      fill_in "Year", with: current_year.to_s
    end
  end

  def fill_in_different_dates
    current_year = AcademicYearCalculator.current_academic_year
    choose "No"
    within_fieldset("What is the partnership start date?") do
      fill_in "Day", with: "1"
      fill_in "Month", with: "9"
      fill_in "Year", with: current_year.to_s
    end
  end

  # A partnership that has already started, so the edit journey offers the
  # steps and the end journey is available. Sampling the whole academic year
  # can pick a future date, which the journey treats as scheduled.
  def started_partnership_duration(academic_year)
    duration = academic_year.duration
    latest_start = [duration.end, Time.zone.today - 1.day].min
    latest_start = duration.begin if latest_start < duration.begin

    rand(duration.begin..latest_start)..
  end

  def create_partnership(provider:, accredited_provider:, duration:)
    partnership = Partnership.new(provider:, accredited_provider:, duration:)
    partnership.partnership_types.build(partnership_type: PartnershipTypeEnum::RECRUITMENT)
    partnership.save!
    partnership
  end

  def display_academic_year(academic_year)
    "#{academic_year.duration.begin.year} to #{academic_year.duration.end.year}"
  end
end
