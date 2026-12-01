module ProviderCreation
  class JourneyCoordinator
    include Rails.application.routes.url_helpers

    def initialize(current_step:, session_manager:, provider: nil, from_check: false, address_session: nil,
                   accreditation_session: nil, from_select: false)
      @current_step = current_step.to_sym
      @session_manager = session_manager
      @provider = provider
      @from_check = from_check
      @address_session = address_session
      @accreditation_session = accreditation_session
      @from_select = from_select
    end

    def next_path
      # If we're in a change flow (from check page with goto=confirm),
      # redirect back to check page after successful submission
      if @from_check && [:onboarding, :first_become_active, :type, :details, :end_date].include?(@current_step)
        return new_provider_confirm_path
      end

      case @current_step
      when :onboarding
        new_provider_first_become_active_path
      when :first_become_active
        new_provider_is_the_provider_accredited_path
      when :is_the_provider_accredited
        new_provider_type_path
      when :type
        new_provider_details_path
      when :details
        provider = load_provider
        if provider&.accredited?
          providers_setup_accreditations_accreditation_path
        else
          providers_setup_addresses_address_path
        end
      when :accreditation
        providers_setup_accreditations_start_date_path(**journey_params)
      when :start_date
        providers_setup_accreditations_end_date_required_path(**journey_params)
      when :end_date_required
        providers_setup_accreditations_end_date_path(**journey_params)
      when :end_date
        providers_setup_addresses_find_path
      when :address, :address_find, :address_select, :address_manual_entry
        providers_setup_addresses_types_path
      when :address_types
        new_provider_confirm_path
      else
        raise ArgumentError, "Unknown step: #{@current_step}"
      end
    end

    def address_entry_path
      # Determines which address page to navigate to based on journey state
      if search_results_available? && !address_manual_entry_only?
        providers_setup_addresses_select_path
      else
        providers_setup_addresses_address_path(skip_finder: "true")
      end
    end

    def back_path
      # If coming from check page (change flow), handle unwinding
      if @from_check
        return unwind_from_check_page
      end

      # Normal flow - return to previous step in journey
      case @current_step
      when :onboarding
        providers_path
      when :first_become_active
        new_provider_onboarding_path
      when :is_the_provider_accredited
        new_provider_first_become_active_path
      when :type
        new_provider_is_the_provider_accredited_path
      when :details
        new_provider_type_path
      when :accreditation
        new_provider_details_path
      when :start_date
        providers_setup_accreditations_accreditation_path
      when :end_date_required
        providers_setup_accreditations_start_date_path
      when :end_date
        providers_setup_accreditations_end_date_required_path
      when :address_find
        # Back from find page goes to previous provider step
        back_to_previous_provider_step
      when :address_select
        # Back from select page goes to find page (with search preserved)
        providers_setup_addresses_find_path
      when :address_manual_entry
        # Back from manual entry - check if we came from select
        if @from_select || search_results_available?
          providers_setup_addresses_select_path
        else
          # Direct entry, back to find page
          providers_setup_addresses_find_path
        end
      when :address_types
        # Back from address types page - use shared address entry path logic
        address_entry_path
      when :check_answers
        providers_setup_addresses_types_path
      else
        raise ArgumentError, "Unknown step: #{@current_step}"
      end
    end

  private

    def journey_params
      @from_check ? { goto: "confirm" } : {}
    end

    def load_provider
      @provider || @session_manager.load_provider
    end

    def unwind_from_check_page
      if @current_step == :address_find && search_results_available?
        return providers_setup_addresses_select_path(goto: "confirm")
      end

      new_provider_confirm_path
    end

    # Determine which provider step comes before the address journey
    def back_to_previous_provider_step
      provider = load_provider
      if provider&.accredited?
        providers_setup_accreditations_end_date_required_path
      else
        new_provider_details_path
      end
    end

    def search_results_available?
      return false unless @address_session

      search_data = @address_session.load_search
      search_data.present? && search_data[:results]&.any?
    end

    def address_manual_entry_only?
      return false unless @address_session

      address_data = @address_session.load_address
      address_data&.dig(:manual_entry) == true || address_data&.dig("manual_entry") == true
    end
  end
end
