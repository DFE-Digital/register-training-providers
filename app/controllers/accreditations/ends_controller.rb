module Accreditations
  class EndsController < ApplicationController
    rate_limit to: 3, within: 3.minutes, only: :update, by: -> { current_user.id }

    def show
      authorize provider, :manage_accreditations?

      unless accreditation.can_be_ended?
        redirect_to provider_accreditations_path(provider),
                    flash: { alert: I18n.t("flash_message.alert.accreditation.end_failed") }
      end
    end

    def update
      authorize provider, :manage_accreditations?

      if accreditation.end!
        redirect_to provider_accreditations_path(provider),
                    flash: { success: I18n.t("flash_message.success.check.accreditation.ended") }
      else
        redirect_to provider_accreditations_path(provider),
                    flash: { alert: I18n.t("flash_message.alert.accreditation.end_failed") }
      end
    end

  private

    def accreditation
      @accreditation ||= provider.accreditations.kept.find(params.expect(:id))
    end

    def provider
      @provider ||= Provider.kept.find(params.expect(:provider_id))
    end
  end
end
