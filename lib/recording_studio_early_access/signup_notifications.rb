# frozen_string_literal: true

module RecordingStudioEarlyAccess
  module SignupNotifications
    TYPE = :early_access_signup
    SCREEN_KEY = "early_access_registrations"
    COPY_PREFIX = "recording_studio_early_access.notifications.early_access_signup"
    TYPE_OPTIONS = {
      label_key: "#{COPY_PREFIX}.label",
      description_key: "#{COPY_PREFIX}.description",
      title_key: "#{COPY_PREFIX}.title",
      body_key: "#{COPY_PREFIX}.body",
      trigger_key: "#{COPY_PREFIX}.trigger",
      audience: :admin,
      scope: :optional_root,
      category: :system,
      allowed_cadences: %i[individual daily every_other_day weekly biweekly monthly],
      default_cadence: :individual,
      required_cadence: nil,
      params: [:email],
      sample_params: { email: "alex@example.com" }
    }.freeze

    module_function

    def register!
      return unless notifications_ready?

      RecordingStudioNotifications.register_notification_type(TYPE, **type_options)
    end

    def notify!(registration)
      return unless notifications_ready?
      return if registration.nil?

      RecordingStudioNotifications.notify_admin(
        notification_type: TYPE,
        idempotency_key: "early-access-signup/#{registration.id}",
        params: { email: registration.email },
        url: registrations_admin_path
      )
    rescue StandardError => e
      report_failure(e)
    end

    def notifications_ready?
      defined?(RecordingStudioNotifications) &&
        RecordingStudioNotifications.respond_to?(:notify_admin) &&
        RecordingStudioNotifications.respond_to?(:register_notification_type)
    end

    def type_options
      TYPE_OPTIONS.merge(available_channels: available_channels)
    end

    def available_channels
      (RecordingStudioNotifications.channels.keys | %i[in_app email push])
    end

    def registrations_admin_path
      return unless defined?(RecordingStudioAdmin) && RecordingStudioAdmin.respond_to?(:screen_path)

      RecordingStudioAdmin.screen_path(SCREEN_KEY)
    end

    def report_failure(error)
      if defined?(Rails) && Rails.respond_to?(:logger) && Rails.logger
        Rails.logger.error(
          "[RecordingStudioEarlyAccess] early access signup notification failed: " \
          "#{error.class}: #{error.message}"
        )
      end
      return unless defined?(Rails) && Rails.respond_to?(:error) && Rails.error

      Rails.error.report(error, handled: true)
    end
    private_class_method :type_options, :available_channels, :registrations_admin_path, :report_failure
  end
end
