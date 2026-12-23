# frozen_string_literal: true

require "test_helper"

class EarlyAccessSignupNotificationIntegrationTest < ActionDispatch::IntegrationTest
  self.use_transactional_tests = false

  setup do
    Rails.cache.clear
    @previous_enabled = RecordingStudioEarlyAccess.enabled?
    RecordingStudioEarlyAccess.configuration.enabled = true
    @emails = []
    @stub = install_notifications_stub
    RecordingStudioEarlyAccess::SignupNotifications.register!
  end

  teardown do
    RecordingStudioEarlyAccess.configuration.enabled = @previous_enabled
    RecordingStudioEarlyAccess::Registration.where(email: @emails).delete_all
    remove_notifications_stub
  end

  test "a public signup notifies admins once" do
    email = unique_email("public")

    post signup_path, params: { email: email }

    assert_response :success
    registration = RecordingStudioEarlyAccess::Registration.find_by!(email: email)
    assert_equal 1, @stub.deliveries.size
    delivery = @stub.deliveries.first
    assert_equal :early_access_signup, delivery[:notification_type]
    assert_equal "early-access-signup/#{registration.id}", delivery[:idempotency_key]
    assert_equal({ email: email }, delivery[:params])
    if RecordingStudioAdmin.respond_to?(:screen_path)
      assert_equal RecordingStudioAdmin.screen_path("early_access_registrations"), delivery[:url]
    else
      assert_nil delivery[:url]
    end
  end

  test "a duplicate public signup does not notify again" do
    email = unique_email("public-dup")
    post signup_path, params: { email: email }
    @stub.deliveries.clear

    post signup_path, params: { email: email }

    assert_response :success
    assert_empty @stub.deliveries
    assert_equal 1, RecordingStudioEarlyAccess::Registration.where(email: email).count
  end

  test "an invalid public signup does not notify" do
    post signup_path, params: { email: "not-an-email" }

    assert_response :unprocessable_entity
    assert_empty @stub.deliveries
  end

  test "notify_admin failure still accepts the public signup" do
    email = unique_email("public-boom")
    @stub.raise_on_notify = true

    post signup_path, params: { email: email }

    assert_response :success
    assert RecordingStudioEarlyAccess::Registration.exists?(email: email)
  end

  private

  def signup_path
    recording_studio_early_access.registrations_path
  end

  def unique_email(label)
    email = "#{label}-#{SecureRandom.hex(4)}@example.com"
    @emails << email
    email
  end

  def install_notifications_stub
    remove_notifications_stub
    stub = NotificationsStub.new
    api = Module.new
    api.define_singleton_method(:channels) { stub.channels }
    api.define_singleton_method(:register_notification_type) { |type, **options| stub.register_notification_type(type, **options) }
    api.define_singleton_method(:notify_admin) { |**attributes| stub.notify_admin(**attributes) }
    Object.const_set(:RecordingStudioNotifications, api)
    stub
  end

  def remove_notifications_stub
    Object.send(:remove_const, :RecordingStudioNotifications) if defined?(RecordingStudioNotifications)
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
      { in_app: :in_app }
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
