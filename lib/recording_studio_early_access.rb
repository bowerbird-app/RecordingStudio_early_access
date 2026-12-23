# frozen_string_literal: true

require "recording_studio"
require "recording_studio_external_embed"
require "recording_studio_early_access/version"
require "recording_studio_early_access/engine"
require "recording_studio_early_access/configuration"
require "recording_studio_early_access/landing_video"
require "recording_studio_early_access/signup_notifications"

module RecordingStudioEarlyAccess
  class << self
    def configuration
      @configuration ||= Configuration.new
    end

    def deprecator
      @deprecator ||= ActiveSupport::Deprecation.new("2.0", "RecordingStudioEarlyAccess")
    end

    def deprecate_video_title!
      deprecator.warn(
        "The video dialog title setting does nothing. The dialog is named by the play button text."
      )
    end

    def configure
      yield(configuration) if block_given?
    end

    def enabled?
      configuration.enabled
    end

    def register_admin!
      return unless defined?(RecordingStudioAdmin)

      RecordingStudioAdmin.register_section(Admin::EarlyAccessSection)
      RecordingStudioAdmin.register_screen(Admin::EarlyAccessScreen)
      RecordingStudioAdmin.register_widget(Admin::EarlyAccessCount)
      RecordingStudioAdmin.register_resource(Admin::EarlyAccessResource)
    end

    def registrations_path
      mounted_routes.registrations_path
    end

    def registration_path(registration)
      mounted_routes.registration_path(registration)
    end

    def export_registrations_path
      mounted_routes.export_registrations_path
    end

    def landing_path
      mounted_routes.landing_path
    end

    def mounted_routes
      helpers = Rails.application.routes.url_helpers
      return helpers.recording_studio_early_access if helpers.respond_to?(:recording_studio_early_access)

      Engine.routes.url_helpers
    end
  end
end
