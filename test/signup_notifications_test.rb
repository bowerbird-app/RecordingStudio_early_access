# frozen_string_literal: true

require "test_helper"
require "yaml"

class SignupNotificationsTest < Minitest::Test
  TYPE = :early_access_signup
  ALLOWED_CADENCES = %i[individual daily every_other_day weekly biweekly monthly].freeze
  Registration = Struct.new(:id, :email, keyword_init: true)

  def teardown
    remove_notifications_stub
    remove_admin_stub
  end

  def test_register_and_notify_are_noops_when_notifications_is_absent
    refute defined?(RecordingStudioNotifications)

    assert_nil RecordingStudioEarlyAccess::SignupNotifications.register!
    assert_nil RecordingStudioEarlyAccess::SignupNotifications.notify!(
      Registration.new(id: "missing", email: "alex@example.com")
    )
  end

  def test_register_writes_the_admin_early_access_signup_type
    stub = install_notifications_stub

    RecordingStudioEarlyAccess::SignupNotifications.register!
    RecordingStudioEarlyAccess::SignupNotifications.register!

    assert_equal 2, stub.registrations.size
    type, options = stub.registrations.last
    assert_equal TYPE, type
    assert_equal "recording_studio_early_access.notifications.early_access_signup.label", options[:label_key]
    description_key = "recording_studio_early_access.notifications.early_access_signup.description"
    assert_equal description_key, options[:description_key]
    assert_equal "recording_studio_early_access.notifications.early_access_signup.title", options[:title_key]
    assert_equal "recording_studio_early_access.notifications.early_access_signup.body", options[:body_key]
    assert_equal "recording_studio_early_access.notifications.early_access_signup.trigger", options[:trigger_key]
    assert_equal :admin, options[:audience]
    assert_equal :optional_root, options[:scope]
    assert_equal :system, options[:category]
    assert_equal ALLOWED_CADENCES, options[:allowed_cadences]
    assert_equal :individual, options[:default_cadence]
    assert_nil options[:required_cadence]
    assert_equal %i[in_app slack email push], options[:available_channels]
    assert_equal [:email], options[:params]
    assert_equal({ email: "alex@example.com" }, options[:sample_params])
  end

  def test_notify_calls_notify_admin_with_the_signup_contract
    stub = install_notifications_stub
    install_admin_stub("/admin/screens/early_access_registrations")
    registration = Registration.new(id: "reg-1", email: "alex@example.com")

    RecordingStudioEarlyAccess::SignupNotifications.notify!(registration)

    assert_equal 1, stub.deliveries.size
    delivery = stub.deliveries.first
    assert_equal TYPE, delivery[:notification_type]
    assert_equal "early-access-signup/reg-1", delivery[:idempotency_key]
    assert_equal({ email: "alex@example.com" }, delivery[:params])
    assert_equal "/admin/screens/early_access_registrations", delivery[:url]
  end

  def test_notify_omits_a_url_when_admin_cannot_resolve_the_screen
    stub = install_notifications_stub
    registration = Registration.new(id: "reg-2", email: "bea@example.com")

    RecordingStudioEarlyAccess::SignupNotifications.notify!(registration)

    assert_nil stub.deliveries.first[:url]
  end

  def test_notify_is_a_noop_without_a_registration
    stub = install_notifications_stub

    assert_nil RecordingStudioEarlyAccess::SignupNotifications.notify!(nil)
    assert_empty stub.deliveries
  end

  def test_register_and_notify_are_noops_when_notifications_lacks_the_admin_api
    incomplete = Module.new
    Object.const_set(:RecordingStudioNotifications, incomplete)

    refute RecordingStudioEarlyAccess::SignupNotifications.notifications_ready?
    assert_nil RecordingStudioEarlyAccess::SignupNotifications.register!
    assert_nil RecordingStudioEarlyAccess::SignupNotifications.notify!(
      Registration.new(id: "reg-4", email: "dee@example.com")
    )
  end

  def test_notify_swallows_notify_admin_failures
    stub = install_notifications_stub
    stub.raise_on_notify = true
    registration = Registration.new(id: "reg-3", email: "cam@example.com")

    assert_nil RecordingStudioEarlyAccess::SignupNotifications.notify!(registration)
  end

  def test_locale_copy_matches_the_registered_keys
    copy = YAML.load_file(File.expand_path("../config/locales/en.yml", __dir__))
    keys = copy.dig("en", "recording_studio_early_access", "notifications", "early_access_signup")

    assert_equal "New early access signup", keys["label"]
    assert_equal "Notify admins when someone signs up for early access.", keys["description"]
    assert_equal "New early access signup", keys["title"]
    assert_equal "%{email} signed up for early access.", keys["body"] # rubocop:disable Style/FormatStringToken
    assert_equal "Sent when a new early access email signs up.", keys["trigger"]
  end

  def test_engine_registers_signup_notifications_on_to_prepare
    source = File.read(File.expand_path("../lib/recording_studio_early_access/engine.rb", __dir__))

    assert_includes source, 'initializer "recording_studio_early_access.signup_notifications"'
    assert_includes source, "RecordingStudioEarlyAccess::SignupNotifications.register!"
  end

  private

  def install_notifications_stub
    remove_notifications_stub
    stub = NotificationsStub.new
    api = Module.new
    api.define_singleton_method(:channels) { stub.channels }
    api.define_singleton_method(:register_notification_type) do |type, **options|
      stub.register_notification_type(type, **options)
    end
    api.define_singleton_method(:notify_admin) { |**attributes| stub.notify_admin(**attributes) }
    Object.const_set(:RecordingStudioNotifications, api)
    stub
  end

  def remove_notifications_stub
    Object.send(:remove_const, :RecordingStudioNotifications) if defined?(RecordingStudioNotifications)
  end

  def install_admin_stub(path)
    remove_admin_stub
    admin = Module.new
    admin.define_singleton_method(:screen_path) { |_key| path }
    Object.const_set(:RecordingStudioAdmin, admin)
  end

  def remove_admin_stub
    return unless defined?(RecordingStudioAdmin)
    return if RecordingStudioAdmin.is_a?(Class)

    Object.send(:remove_const, :RecordingStudioAdmin)
  end

  class NotificationsStub
    attr_reader :registrations, :deliveries
    attr_accessor :raise_on_notify

    def initialize
      @registrations = []
      @deliveries = []
      @raise_on_notify = false
    end

    def channels
      { in_app: :in_app, slack: :slack }
    end

    def register_notification_type(type, **options)
      @registrations << [type, options]
    end

    def notify_admin(**attributes)
      raise StandardError, "notify failed" if raise_on_notify

      @deliveries << attributes
    end
  end
end
