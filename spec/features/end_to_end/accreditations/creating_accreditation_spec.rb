require "rails_helper"

RSpec.describe "Creating accreditation", type: :feature do
  before do
    given_i_am_an_authenticated_user
  end

  context "with valid data" do
    let(:provider) { create(:provider, :hei_without_accreditation) }

    scenario "Market Regulation user creates accreditation for an unaccredited provider with no end date" do
      given_i_am_authenticated(user: create(:user, :mr))

      visit provider_accreditations_path(provider)
      click_link "Add accreditation"

      fill_in "What is the accreditation number?", with: "1234"
      click_button "Continue"

      within_fieldset("When does the accreditation start?") do
        fill_in "Day", with: "1"
        fill_in "Month", with: "1"
        fill_in "Year", with: Date.current.year.to_s
      end

      click_button "Continue"
      choose "No"
      click_button "Continue"
      click_button "Save accreditation"

      expect(page).to have_content("Accreditation added")
      expect(provider.reload.accreditation_status).to eq("accredited")
    end

    scenario "Market Regulation user creates accreditation for an unaccredited provider with an end date" do
      given_i_am_authenticated(user: create(:user, :mr))

      visit provider_accreditations_path(provider)
      click_link "Add accreditation"

      fill_in "What is the accreditation number?", with: "1234"
      click_button "Continue"

      within_fieldset("When does the accreditation start?") do
        fill_in "Day", with: "1"
        fill_in "Month", with: "1"
        fill_in "Year", with: Date.current.year.to_s
      end

      click_button "Continue"

      choose "Yes"
      click_button "Continue"

      within_fieldset("When does the accreditation end?") do
        fill_in "Day", with: "1"
        fill_in "Month", with: "12"
        fill_in "Year", with: (Date.current.year + 1).to_s
      end

      click_button "Continue"
      click_button "Save accreditation"

      expect(page).to have_content("Accreditation added")
      expect(provider.reload.accreditation_status).to eq("accredited")
    end

    scenario "HEI provider creates accreditation" do
      visit provider_accreditations_path(provider)

      expect(page).to have_content("There are no accreditations for #{provider.operating_name}")

      click_link "Add accreditation"

      expect(page).to have_content("What is the accreditation number?")

      start_year = Date.current.year
      fill_in "What is the accreditation number?", with: "1234"

      click_button "Continue"

      within_fieldset("When does the accreditation start?") do
        fill_in "Day", with: "1"
        fill_in "Month", with: "1"
        fill_in "Year", with: start_year.to_s
      end

      click_button "Continue"

      choose "No"
      click_button "Continue"

      expect(page).to have_content("Check your answers")
      expect(page).to have_content("1234")
      expect(page).to have_content("1 January #{start_year}")
      expect(page).to have_content("Not entered")

      click_button "Save accreditation"

      expect(page).to have_content("Accreditation added")
      expect(page).to have_content("Accreditation 1234")

      provider.reload
      expect(provider.accreditation_status).to eq("accredited")
    end

    scenario "SCITT provider creates accreditation" do
      scitt_provider = create(:provider, :scitt, :accredited)
      visit provider_accreditations_path(scitt_provider)

      click_link "Add accreditation"

      start_year = Date.current.year + 3
      end_year = Date.current.year + 4
      fill_in "What is the accreditation number?", with: "5678"
      click_button "Continue"

      within_fieldset("When does the accreditation start?") do
        fill_in "Day", with: "15"
        fill_in "Month", with: "6"
        fill_in "Year", with: start_year.to_s
      end

      click_button "Continue"

      within_fieldset("When does the accreditation end?") do
        fill_in "Day", with: "31"
        fill_in "Month", with: "12"
        fill_in "Year", with: end_year.to_s
      end

      click_button "Continue"

      expect(page).to have_content("15 June #{start_year}")
      expect(page).to have_content("31 December #{end_year}")

      click_button "Save accreditation"

      expect(page).to have_content("Accreditation added")
      expect(page).to have_content("Accreditation 5678")
    end
  end

  context "with invalid data" do
    let(:provider) { create(:provider, :hei_without_accreditation) }

    scenario "missing accreditation number" do
      visit new_accreditation_path(provider_id: provider.id)

      click_button "Continue"

      expect(page).to have_error_summary("Enter an accredited provider number")
      expect(TemporaryRecord.count).to eq(0)
    end

    scenario "missing start date" do
      visit new_accreditation_path(provider_id: provider.id)

      fill_in "What is the accreditation number?", with: "1234"

      click_button "Continue"

      expect(page).to have_content("When does the accreditation start?")

      click_button "Continue"

      expect(page).to have_error_summary("Enter accreditation start date")
    end

    scenario "invalid number format for HEI" do
      visit new_accreditation_path(provider_id: provider.id)

      fill_in "What is the accreditation number?", with: "5678"

      click_button "Continue"

      expect(page).to have_error_summary("Enter accredited provider number in the correct format, like 1234")
    end

    scenario "invalid number format for SCITT" do
      scitt_provider = create(:provider, :scitt, :accredited)
      visit new_accreditation_path(provider_id: scitt_provider.id)

      fill_in "What is the accreditation number?", with: "1678"

      click_button "Continue"

      expect(page).to have_error_summary("Enter accredited provider number in the correct format, like 5678")
    end

    context "with existing accreditation" do
      let(:existing_accreditation) { create(:accreditation, start_date: 1.year.ago, end_date: 1.year.from_now, provider: provider) }

      before { existing_accreditation }

      scenario "start date overlaps with existing accreditation" do
        visit new_accreditation_path(provider_id: provider.id)

        fill_in "What is the accreditation number?", with: "1234"

        click_button "Continue"

        within_fieldset("When does the accreditation start?") do
          fill_in "Day", with: Date.current.day
          fill_in "Month", with: Date.current.month
          fill_in "Year", with: Date.current.year
        end

        click_button "Continue"

        expect(page).to have_error_summary("Start date must not overlap with other accreditation")
      end

      scenario "end date overlaps with existing accreditation" do
        visit new_accreditation_path(provider_id: provider.id)

        fill_in "What is the accreditation number?", with: "1234"

        click_button "Continue"

        within_fieldset("When does the accreditation start?") do
          fill_in "Day", with: Date.current.day
          fill_in "Month", with: Date.current.month
          fill_in "Year", with: Date.current.year - 2
        end

        click_button "Continue"

        within_fieldset("When does the accreditation end?") do
          fill_in "Day", with: Date.current.day
          fill_in "Month", with: Date.current.month
          fill_in "Year", with: Date.current.year
        end

        click_button "Continue"

        expect(page).to have_error_summary("End date must not overlap with other accreditation")
      end
    end
  end

  context "check answers flow" do
    let(:provider) { create(:provider, :hei_without_accreditation) }

    scenario "can change values and resubmit" do
      visit new_accreditation_path(provider_id: provider.id)

      start_year = Date.current.year
      fill_in "What is the accreditation number?", with: "1234"

      click_button "Continue"

      within_fieldset("When does the accreditation start?") do
        fill_in "Day", with: "1"
        fill_in "Month", with: "1"
        fill_in "Year", with: start_year.to_s
      end

      click_button "Continue"

      choose "No"
      click_button "Continue"

      expect(page).to have_content("Check your answers")
      expect(page).to have_content("1234")

      click_link "Change", match: :first

      expect(page).to have_field("What is the accreditation number?", with: "1234")

      fill_in "What is the accreditation number?", with: "1999"

      click_button "Continue"

      expect(page).to have_field("Day", with: "1")
      expect(page).to have_field("Month", with: "1")
      expect(page).to have_field("Year", with: start_year.to_s)

      click_button "Continue"

      click_button "Continue"

      expect(page).to have_content("1999")

      click_button "Save accreditation"

      expect(page).to have_content("Accreditation added")
      expect(page).to have_content("Accreditation 1999")
    end

    scenario "can cancel and return to index" do
      visit new_accreditation_path(provider_id: provider.id)

      fill_in "What is the accreditation number?", with: "1234"

      click_link "Cancel"

      expect(page).to have_current_path(provider_accreditations_path(provider))
      expect(TemporaryRecord.count).to eq(0)
    end
  end
end
