require "rails_helper"

RSpec.describe "Creating partnership", type: :feature do
  before do
    given_i_am_an_authenticated_user
  end

  context "when accredited provider adds unaccredited partner" do
    let(:accredited_provider) { create(:provider, :accredited) }
    let!(:unaccredited_partner) { create(:provider, :hei_without_accreditation, operating_name: "Test Training Partner") }
    let!(:academic_year) { create(:academic_year) }

    scenario "successfully creates a partnership", js: true do
      visit provider_partnerships_path(accredited_provider)

      expect(page).to have_content("Partnerships")

      within(".govuk-button-group") do
        click_link "Add partnership"
      end

      expect(page).to have_content("Enter training partner name")

      select_partner(unaccredited_partner.operating_name)
      click_button "Continue"

      expect(page).to have_content("Select partnership types")

      check "Recruitment", allow_label_click: true
      click_button "Continue"

      expect(page).to have_content("Does the partnership start today?")

      fill_in_start_date
      click_button "Continue"

      expect(page).to have_content("Does the partnership have an end date?")
      choose_no_end_date

      expect(page).to have_content("Select academic years")

      check display_academic_year(academic_year), allow_label_click: true
      click_button "Continue"

      expect(page).to have_content("Check your answers")
      expect(page).to have_content(accredited_provider.operating_name)
      expect(page).to have_content(unaccredited_partner.operating_name)

      click_button "Save partnership"

      expect(page).to have_content("Partnership with #{unaccredited_partner.operating_name} added")
      expect(page).to have_current_path(provider_partnerships_path(accredited_provider))

      accredited_provider.reload
      expect(accredited_provider.partnerships.count).to eq(1)

      partnership = accredited_provider.partnerships.first
      expect(partnership.provider).to eq(unaccredited_partner)
      expect(partnership.accredited_provider).to eq(accredited_provider)
    end
  end

  context "when unaccredited provider adds accredited partner" do
    let(:unaccredited_provider) { create(:provider, :hei_without_accreditation) }
    let!(:accredited_partner) { create(:provider, :hei, operating_name: "Accredited University") }
    let!(:academic_year) { create(:academic_year) }

    scenario "successfully creates a partnership" do
      visit provider_partnerships_path(unaccredited_provider)

      expect(page).to have_content("Partnerships")

      within(".govuk-button-group") do
        click_link "Add partnership"
      end

      expect(page).to have_content("Enter accredited provider name")

      select_partner(accredited_partner.operating_name)
      click_button "Continue"

      check "Recruitment", allow_label_click: true
      click_button "Continue"

      fill_in_start_date
      click_button "Continue"

      choose_no_end_date

      check display_academic_year(academic_year), allow_label_click: true
      click_button "Continue"

      expect(page).to have_content("Check your answers")

      click_button "Save partnership"

      expect(page).to have_content("Partnership with #{accredited_partner.operating_name} added")

      unaccredited_provider.reload
      expect(unaccredited_provider.partnerships.count).to eq(1)

      partnership = unaccredited_provider.partnerships.first
      expect(partnership.provider).to eq(unaccredited_provider)
      expect(partnership.accredited_provider).to eq(accredited_partner)
    end
  end

  context "with validation errors" do
    let(:provider) { create(:provider, :accredited) }
    let!(:partner) { create(:provider, :hei_without_accreditation) }
    let!(:academic_year) { create(:academic_year) }

    scenario "shows error when no partner selected" do
      visit provider_partnership_step_path(provider)

      click_button "Continue"

      expect(page).to have_content("Error")
      expect(page).to have_content("Enter training partner name, code, UKPRN or URN")
    end

    scenario "shows error when no partnership type selected" do
      visit provider_partnership_step_path(provider)

      select_partner(partner.operating_name)
      click_button "Continue"

      click_button "Continue"

      expect(page).to have_content("Select at least one partnership type")
    end

    scenario "shows error when no start date entered" do
      visit provider_partnership_step_path(provider)

      select_partner(partner.operating_name)
      click_button "Continue"

      check "Recruitment", allow_label_click: true
      click_button "Continue"

      choose "No", allow_label_click: true
      click_button "Continue"

      expect(page).to have_content("Error")
      expect(page).to have_content("Enter date the partnership started")
    end

    scenario "shows error when no academic year selected" do
      visit provider_partnership_step_path(provider)

      select_partner(partner.operating_name)
      click_button "Continue"

      check "Recruitment", allow_label_click: true
      click_button "Continue"

      fill_in_start_date
      click_button "Continue"

      choose_no_end_date

      click_button "Continue"

      expect(page).to have_content("Error")
      expect(page).to have_content("Select at least one academic year")
    end
  end

  context "cancellation flow" do
    let(:provider) { create(:provider, :accredited) }
    let!(:partner) { create(:provider, :hei_without_accreditation) }

    scenario "can cancel and return to partnerships" do
      visit provider_partnership_step_path(provider)

      select_partner(partner.operating_name)

      click_link "Cancel"

      expect(page).to have_current_path(provider_partnerships_path(provider))
      expect(provider.partnerships.count).to eq(0)
    end
  end

private

  def select_partner(name)
    if page.has_css?(".autocomplete__input", visible: :all)
      # The autocomplete replaces its menu as it filters, so querying
      # visibility on those nodes races with the replacement and Chrome
      # reports "Node with given id does not belong to the document".
      # Ignore visibility for the lookups and select with the keyboard.
      input = find(".autocomplete__input", visible: :all)
      input.set(name)
      page.has_css?(".autocomplete__option", text: name, visible: :all)
      input.send_keys(:down, :enter)
    else
      find("select[name='find_partner[partner_id]']", visible: :all)
        .find("option", text: name, visible: :all)
        .select_option
    end
  end

  def fill_in_start_date
    current_year = AcademicYearCalculator.current_academic_year
    choose "No", allow_label_click: true
    within_fieldset("What is the partnership start date?") do
      fill_in "Day", with: "1"
      fill_in "Month", with: "9"
      fill_in "Year", with: current_year.to_s
    end
  end

  def choose_no_end_date
    choose "No", allow_label_click: true
    click_button "Continue"
  end

  def display_academic_year(academic_year)
    "#{academic_year.duration.begin.year} to #{academic_year.duration.end.year}"
  end
end
