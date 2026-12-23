# frozen_string_literal: true

require "test_helper"

class EarlyAccessSignupNotificationTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  TYPE = :early_access_signup
  ALLOWED_CADENCES = %i[individual daily every_other_day weekly biweekly monthly].freeze

  setup do
    @emails = []
    @stub = install_notifications_stub
    RecordingStudioEarlyAccess::SignupNotifications.register!
  end

  teardown do
    RecordingStudioEarlyAccess::Registration.where(email: @emails).delete_all
    remove_notifications_stub
  end

  test "register stores the admin early access signup type" do
    type, options = @stub.registrations.last

    assert_equal TYPE, type
    assert_equal :admin, options[:audience]
    assert_equal :optional_root, options[:scope]
    assert_equal :system, options[:category]
    assert_equal ALLOWED_CADENCES, options[:allowed_cadences]
    assert_equal :individual, options[:default_cadence]
    assert_nil options[:required_cadence]
    assert_includes options[:available_channels], :in_app
    assert_includes options[:available_channels], :email
    assert_includes options[:available_channels], :push
    assert_equal [:email], options[:params]
    assert_equal({ email: "alex@example.com" }, options[:sample_params])
    assert_equal "New early access signup", I18n.t(options[:label_key])
    assert_equal "Notify admins when someone signs up for early access.", I18n.t(options[:description_key])
    assert_equal "New early access signup", I18n.t(options[:title_key])
    assert_equal "%{email} signed up for early access.", I18n.t(options[:body_key])
    assert_equal "Sent when a new early access email signs up.", I18n.t(options[:trigger_key])
  end

  test "a created registration notifies admins after commit" do
    email = unique_email("created")
    result = RecordingStudioEarlyAccess::Registration.register(email)

    assert_equal :created, result.status
    assert_equal 1, @stub.deliveries.size
    delivery = @stub.deliveries.first
    assert_equal TYPE, delivery[:notification_type]
    assert_equal "early-access-signup/#{result.registration.id}", delivery[:idempotency_key]
    assert_equal({ email: email }, delivery[:params])
    if expected_admin_url
      assert_equal expected_admin_url, delivery[:url]
    else
      assert_nil delivery[:url]
    end
  end

  test "a duplicate registration does not notify" do
    email = unique_email("duplicate")
    RecordingStudioEarlyAccess::Registration.register(email)
    @stub.deliveries.clear

    result = RecordingStudioEarlyAccess::Registration.register(email)

    assert_equal :duplicate, result.status
    assert_empty @stub.deliveries
  end

  test "an invalid registration does not notify" do
    result = RecordingStudioEarlyAccess::Registration.register("not-an-email")

    assert_equal :invalid, result.status
    assert_empty @stub.deliveries
  end

  test "a rolled back registration does not notify" do
    email = unique_email("rollback")

    ActiveRecord::Base.transaction do
      RecordingStudioEarlyAccess::Registration.register(email)
      raise ActiveRecord::Rollback
    end

    refute RecordingStudioEarlyAccess::Registration.exists?(email: email)
    assert_empty @stub.deliveries
  end

  test "notify_admin failure still stores the registration" do
    email = unique_email("boom")
    @stub.raise_on_notify = true

    result = RecordingStudioEarlyAccess::Registration.register(email)

    assert_equal :created, result.status
    assert RecordingStudioEarlyAccess::Registration.exists?(email: email)
  end

  private

  def expected_admin_url
    return unless RecordingStudioAdmin.respond_to?(:screen_path)

    RecordingStudioAdmin.screen_path("early_access_registrations")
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
