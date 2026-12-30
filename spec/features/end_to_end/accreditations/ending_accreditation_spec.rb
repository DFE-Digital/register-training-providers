require "rails_helper"

RSpec.describe "Ending accreditation", type: :feature do
  before do
    given_i_am_an_authenticated_user
  end

  scenario "User can end an accreditation" do
    given_there_is_a_provider_with_an_accreditation
    and_i_navigate_to_the_provider_page
    when_i_click_end_on_the_accreditation
    and_i_confirm_ending_the_accreditation
    then_i_should_be_redirected_to_the_accreditations_page
    and_i_should_see_a_success_message
    and_the_accreditation_should_be_ended
  end

  scenario "User can cancel ending an accreditation" do
    given_there_is_a_provider_with_an_accreditation
    and_i_navigate_to_the_end_accreditation_page
    when_i_click_cancel
    then_i_should_be_redirected_to_the_accreditations_page
    and_the_accreditation_should_still_exist
  end

private

  def given_there_is_a_provider_with_an_accreditation
    provider
    accreditation
  end

  def and_i_navigate_to_the_provider_page
    visit provider_accreditations_path(provider)
  end

  def and_i_navigate_to_the_end_accreditation_page
    visit provider_accreditation_end_path(accreditation, provider_id: provider.id)
  end

  def when_i_click_end_on_the_accreditation
    within(".govuk-summary-card", text: "Accreditation #{accreditation.number}") do
      click_link "End"
    end
  end

  def and_i_confirm_ending_the_accreditation
    expect(page).to have_content("Confirm you want to end #{provider.operating_name}’s accreditation")
    expect(page).to have_content("Accredited provider number")
    expect(page).to have_content(accreditation.number)

    click_button "End accreditation"
  end

  def when_i_click_cancel
    click_link "Cancel"
  end

  def then_i_should_be_redirected_to_the_accreditations_page
    expect(page).to have_current_path(provider_accreditations_path(provider))
  end

  def and_i_should_see_a_success_message
    expect(page).to have_notification_banner("Success", "Accreditation ended")
  end

  def and_the_accreditation_should_be_ended
    expect(accreditation.reload.end_date).to eq Time.zone.today.to_date
  end

  def and_the_accreditation_should_still_exist
    expect(accreditation.reload).not_to be_discarded
  end

  def provider
    @provider ||= create(:provider, :accredited)
  end

  def accreditation
    @accreditation ||= create(:accreditation, :current, provider:)
  end
end
