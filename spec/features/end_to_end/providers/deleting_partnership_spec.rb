require "rails_helper"

RSpec.describe "Deleting partnership", type: :feature do
  before do
    given_i_am_an_authenticated_user
  end

  context "with an existing partnership" do
    let(:provider) { create(:provider, :unaccredited) }
    let(:accredited_provider) { create(:provider, :accredited) }
    let!(:partnership) { create(:partnership, provider:, accredited_provider:) }

    scenario "deletes partnership for provider" do
      visit provider_partnerships_path(provider)

      expect(page).to have_content(provider.operating_name)
      expect(page).to have_content(accredited_provider.operating_name)
      expect(provider.partnerships.kept.count).to eq(1)

      click_link "Delete", match: :first

      expect(page).to have_content("Confirm you want to delete the partnership with #{accredited_provider.operating_name}")
      expect(page).to have_content("Delete partnership")

      expect(page).to have_content("Deleting a partnership is permanent – you cannot undo it.")

      within(".govuk-button-group") do
        expect(page).to have_button("Delete partnership")
        expect(page).to have_link("Cancel", href: provider_partnerships_path(provider))
      end

      click_button "Delete partnership"

      expect(current_path).to eq(provider_partnerships_path(provider))

      expect(page).to have_content("Partnership deleted")

      expect(page).not_to have_content(accredited_provider.operating_name)
      expect(page).to have_content("There are no current partnerships for #{provider.operating_name}")

      expect(provider.partnerships.kept.count).to eq(0)
      expect(provider.partnerships.count).to eq(1)
      expect(partnership.reload.discarded?).to be true
    end

    scenario "cancels deletion and returns to partnerships" do
      visit provider_partnerships_path(provider)

      click_link "Delete", match: :first

      expect(page).to have_content("Confirm you want to delete the partnership with #{accredited_provider.operating_name}")

      click_link "Cancel"

      expect(current_path).to eq(provider_partnerships_path(provider))

      expect(page).to have_content(accredited_provider.operating_name)
      expect(provider.partnerships.kept.count).to eq(1)
      expect(partnership.reload.discarded?).to be false
    end

    scenario "when there is no end date" do
      visit provider_partnerships_path(provider)
      click_link "Delete", match: :first

      expect(page).to have_content("If you do not want to delete the partnership, but update that it has ended, add the partnership end date.")
    end

    scenario "when there is an end date" do
      t = Time.zone.now
      partnership.duration = (t...(t + 1.year))
      partnership.save!
      partnership.reload

      visit provider_partnerships_path(provider)
      click_link "Delete", match: :first

      expect(page).not_to have_content("If you do not want to delete the partnership, but update that it has ended, add the partnership end date.")
    end
  end

  context "with multiple partnerships" do
    let(:provider) { create(:provider, :unaccredited) }
    let(:accredited_provider) { create(:provider, :accredited) }
    let(:other_accredited_provider) { create(:provider, :accredited) }
    let!(:partnership1) do
      create(:partnership,
             provider:,
             accredited_provider:,)
    end

    let!(:partnership2) do
      create(:partnership,
             provider: provider,
             accredited_provider: other_accredited_provider,)
    end

    scenario "deletes one partnership while keeping others" do
      visit provider_partnerships_path(provider)

      expect(page).to have_content(provider.operating_name)
      expect(page).to have_content(accredited_provider.operating_name)
      expect(page).to have_content(other_accredited_provider.operating_name)
      expect(provider.partnerships.kept.count).to eq(2)

      within(".govuk-summary-card", text: accredited_provider.operating_name) do
        click_link "Delete"
      end

      expect(page).to have_content("Confirm you want to delete the partnership with #{accredited_provider.operating_name}")
      expect(page).to have_content("Delete partnership")

      click_button "Delete partnership"

      expect(current_path).to eq(provider_partnerships_path(provider))

      expect(page).to have_content("Partnership deleted")

      expect(page).not_to have_content(accredited_provider.operating_name)
      expect(page).to have_content(other_accredited_provider.operating_name)
      expect(page).to have_content("Current partnerships")
      expect(page).not_to have_content("View historic partnerships")

      expect(provider.partnerships.kept.count).to eq(1)
      expect(provider.partnerships.count).to eq(2)
      expect(partnership1.reload.discarded?).to be true
      expect(partnership2.reload.discarded?).to be false
    end
  end
end
