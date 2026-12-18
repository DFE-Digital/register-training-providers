module Providers
  module Accreditations
    class HistoricController < ApplicationController
      def index
        authorize provider, :show?

        @accreditations = policy_scope(provider.accreditations.historic).order(end_date: :desc)
      end

    private

      def provider
        @provider ||= Provider.find(params.expect(:provider_id))
      end
    end
  end
end
