# frozen_string_literal: true

require "recording_studio_admin"

module RecordingStudioEarlyAccess
  class RegistrationsController < ApplicationController
    include RecordingStudioAdmin::AdminActionAuditing

    layout false

    rate_limit to: 10, within: 1.minute, only: :create

    before_action :require_signed_in_actor, only: %i[destroy export]

    rescue_from RecordingStudioAdmin::AuthorizationFailed, RecordingStudioAdmin::DefinitionNotFound do
      head :forbidden
    end

    def create
      unless RecordingStudioEarlyAccess.enabled?
        head :not_found
        return
      end

      result = Registration.register(params[:email])
      @signup = Signup::Component.new(**Signup::Component.presented(params), result: result)
      render :create, status: (@signup.success? ? :ok : :unprocessable_entity)
    end

    def destroy
      registration = Registration.find(params[:id])
      perform_recording_studio_admin_action!("early_access_registrations", :remove, registration) do
        registration.destroy!
      end
      redirect_back fallback_location: admin_list_path, status: :see_other
    end

    def export
      csv = nil
      perform_recording_studio_admin_action!("early_access_registrations", :export, nil) do
        csv = Registration.to_csv(Registration.matching(Registration.all, params[:search]))
      end
      send_data csv, filename: "early-access.csv", type: "text/csv", disposition: "attachment"
    end

    private

    def require_signed_in_actor
      return if respond_to?(:user_signed_in?, true) && user_signed_in?

      head :unauthorized
    end

    def recording_studio_admin_context
      @recording_studio_admin_context ||= RecordingStudioAdmin::Context.new(
        controller: self,
        current_actor: (current_user if respond_to?(:current_user, true)),
        params: params
      )
    end

    def admin_list_path
      recording_studio_admin_context.admin_screen_path("early_access_registrations")
    end
  end
end
