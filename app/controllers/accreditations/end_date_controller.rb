module Accreditations
  class EndDateController < ApplicationController
    include FormObjectSavePattern
    include AccreditationJourneyController

    helper_method :form_url, :back_path

    def new
      accreditation_data = accreditation_session.load_accreditation
      @provider = provider
      @form = Accreditations::EndDateForm.new((accreditation_data || {}).slice(:start_date, :end_date, :end_date_day,
                                                                               :end_date_month, :end_date_year))

      authorize provider, :manage_accreditations?
    end

    def create
      accreditation_data = accreditation_session.load_accreditation
      @form = Accreditations::EndDateForm.new(
        accreditation_form_params.merge(start_date: accreditation_data&.[](:start_date))
      )
      @form.provider_id = provider.id
      authorize provider, :manage_accreditations?

      if @form.valid?
        accreditation_session.add_attributes(@form.attributes)
        redirect_to success_path
      else
        @provider = provider
        render :new
      end
    end

  private

    def provider
      @provider ||= Provider.find(params.expect(:provider_id))
    end

    def back_path
      return provider_new_accreditation_start_date_path(provider_id: provider.id) if provider.currently_accredited?

      provider_new_accreditation_end_date_required_path(provider_id: provider.id)
    end

    def form_url
      provider_new_accreditation_end_date_path(provider_id: provider.id)
    end

    def success_path
      new_accreditation_confirm_path(provider_id: provider.id)
    end

    def accreditation_form_params
      params.expect(accreditation: [*Accreditations::EndDateForm::PARAM_CONVERSION.keys])
      .transform_keys { |k| Accreditations::EndDateForm::PARAM_CONVERSION.fetch(k, k) }
    end
  end
end
