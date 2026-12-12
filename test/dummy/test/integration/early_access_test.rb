# frozen_string_literal: true

require "test_helper"
require "devise/test/integration_helpers"

class EarlyAccessTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    Rails.cache.clear
    @previous_enabled = RecordingStudioEarlyAccess.enabled?
    RecordingStudioEarlyAccess.configuration.enabled = true
  end

  teardown do
    RecordingStudioEarlyAccess.configuration.enabled = @previous_enabled
    Current.actor = nil
  end

  test "public page renders the default early access form" do
    get root_path

    assert_response :success
    assert_includes response.body, "Get early access"
    assert_includes response.body, "@hotwired/turbo-rails"
    assert_includes response.body, "Be among the first to get access when we launch."
    assert_includes response.body, RecordingStudioEarlyAccess::Signup::Component::FRAME_ID
    assert_includes response.body, "stylesheet"
    assert_includes response.body, 'placeholder="Email address"'
    assert_includes response.body, "sm:flex-row"
    refute_includes response.body, "<label"
  end

  test "custom copy survives a successful submission" do
    post signup_path, params: {
      email: "custom-#{SecureRandom.hex(3)}@example.com",
      heading: "Join the list",
      description: "",
      button_text: "Join",
      success_message: "You are on the list."
    }

    assert_response :success
    assert_includes response.body, "You are on the list."
    assert_includes response.body, "Join the list"
    assert_includes response.body, RecordingStudioEarlyAccess::Signup::Component::FRAME_ID
    assert_includes response.body, "<form"
    assert_includes response.body, 'role="dialog"'
    assert_includes response.body, ">Done</span>"
  end

  test "registers a normalised email without reloading the page" do
    post signup_path, params: {
      email: "  Ada.List@Example.com ",
      success_message: "We'll send you updates and let you know when early access becomes available."
    }, headers: turbo_headers

    assert_response :success
    assert_includes response.body, "You&#39;re on the list"
    assert_includes response.body, "We&#39;ll send you updates and let you know when early access becomes available."
    refute_includes response.body, "&amp;#39;"
    assert_includes response.body, "turbo-frame"
    assert_includes response.body, "<form"
    assert_includes response.body, 'role="dialog"'
    assert_includes response.body, 'placeholder="Email address"'
    refute_includes response.body, "ada.list@example.com"
    assert RecordingStudioEarlyAccess::Registration.exists?(email: "ada.list@example.com")
  end

  test "a blank heading and no card survive an invalid and a valid submission" do
    get bare_signup_path

    assert_response :success
    assert_includes response.body, 'placeholder="Email address"'
    assert_match(/name="card"[^>]*value="false"/, response.body)
    refute_includes response.body, "fp-heading"
    refute_includes response.body, "fp-card"

    bare = { heading: "", description: "", button_text: "Join", card: "false" }

    post signup_path, params: bare.merge(email: "not-an-email"), headers: turbo_headers

    assert_response :unprocessable_entity
    assert_includes response.body, "Enter a valid email address."
    refute_includes response.body, 'role="dialog"'
    assert_includes response.body, "Join"
    assert_match(/name="card"[^>]*value="false"/, response.body)
    refute_includes response.body, "fp-heading"
    refute_includes response.body, "fp-card"
    refute_includes response.body, "Get early access"

    post signup_path, params: bare.merge(email: "bare-#{SecureRandom.hex(3)}@example.com"), headers: turbo_headers

    assert_response :success
    assert_includes response.body, "on the list"
    assert_includes response.body, "<form"
    assert_includes response.body, 'role="dialog"'
    assert_includes response.body, 'placeholder="Email address"'
    refute_includes response.body, "fp-heading"
    refute_includes response.body, "fp-card"
    refute_includes response.body, "Get early access"
    refute_includes response.body, "Join the list"
  end

  test "rejects a missing or invalid email" do
    post signup_path, params: { email: "   " }

    assert_response :unprocessable_entity
    assert_includes response.body, "Enter an email address."
    refute_includes response.body, 'role="dialog"'

    post signup_path, params: { email: "not-an-email" }

    assert_response :unprocessable_entity
    assert_includes response.body, "Enter a valid email address."
    refute_includes response.body, 'role="dialog"'
    refute RecordingStudioEarlyAccess::Registration.exists?(email: "not-an-email")
  end

  test "a duplicate submission stays successful and stores one row" do
    2.times { post signup_path, params: { email: "Ada.Dup@example.com" } }

    assert_response :success
    assert_includes response.body, "on the list"
    assert_includes response.body, 'role="dialog"'
    assert_includes response.body, "<form"
    refute_includes response.body, "already"
    refute_includes response.body, "ada.dup@example.com"
    assert_equal 1, RecordingStudioEarlyAccess::Registration.where(email: "ada.dup@example.com").count
  end

  test "a disabled form is not shown and does not accept submissions" do
    RecordingStudioEarlyAccess.configuration.enabled = false

    get root_path

    assert_response :success
    refute_includes response.body, "Get early access"

    post signup_path, params: { email: "hidden@example.com" }

    assert_response :not_found
    refute RecordingStudioEarlyAccess::Registration.exists?(email: "hidden@example.com")
  end

  test "registered addresses are not on the public page" do
    RecordingStudioEarlyAccess::Registration.register("private.person@example.com")

    get root_path

    assert_response :success
    refute_includes response.body, "private.person@example.com"

    get "/recording_studio_early_access/registrations"

    assert_response :not_found
  end

  test "submissions without an authenticity token are rejected" do
    ActionController::Base.allow_forgery_protection = true

    post signup_path, params: { email: "forged@example.com" }

    assert_response :unprocessable_entity
    refute RecordingStudioEarlyAccess::Registration.exists?(email: "forged@example.com")
  ensure
    ActionController::Base.allow_forgery_protection = false
  end

  test "the public form rate limits repeated submissions" do
    10.times do |index|
      post signup_path, params: { email: "rate-#{index}@example.com" }
      assert_response :success
    end

    post signup_path, params: { email: "rate-blocked@example.com" }

    assert_response :too_many_requests
    refute RecordingStudioEarlyAccess::Registration.exists?(email: "rate-blocked@example.com")
  end

  test "site admin can see, search, export, and remove addresses" do
    sign_in grant_site_admin!
    RecordingStudioEarlyAccess::Registration.register("ada.search@example.com")
    RecordingStudioEarlyAccess::Registration.register("bea.search@example.com")

    get early_access_section_path

    assert_response :success
    assert_includes response.body, "Early access"
    assert_includes response.body, "People waiting"
    assert_includes response.body, "Download CSV"

    get early_access_screen_path, params: { search: "ada.search" }

    assert_response :success
    assert_includes response.body, "Email address"
    assert_includes response.body, "name=\"search\""

    get recording_studio_admin_admin.screen_table_path("early_access_registrations"), params: { search: "ada.search" }

    assert_response :success
    assert_includes response.body, "ada.search@example.com"
    refute_includes response.body, "bea.search@example.com"

    get recording_studio_early_access.export_registrations_path, params: { search: "ada.search" }

    assert_response :success
    assert_equal "text/csv", response.media_type
    assert_includes response.body, "Email"
    assert_includes response.body, "ada.search@example.com"
    refute_includes response.body, "bea.search@example.com"

    registration = RecordingStudioEarlyAccess::Registration.find_by!(email: "ada.search@example.com")
    delete recording_studio_early_access.registration_path(registration)

    assert_response :see_other
    refute RecordingStudioEarlyAccess::Registration.exists?(email: "ada.search@example.com")
  end

  test "staff actions fail closed" do
    registration = RecordingStudioEarlyAccess::Registration.register("keep@example.com").registration

    get recording_studio_early_access.export_registrations_path
    assert_response :unauthorized

    delete recording_studio_early_access.registration_path(registration)
    assert_response :unauthorized
    assert RecordingStudioEarlyAccess::Registration.exists?(id: registration.id)

    sign_in make_user("not-an-admin@example.com")

    get early_access_screen_path
    assert_response :forbidden

    get recording_studio_early_access.export_registrations_path
    assert_response :forbidden

    delete recording_studio_early_access.registration_path(registration)
    assert_response :forbidden
    assert RecordingStudioEarlyAccess::Registration.exists?(id: registration.id)
  end

  private

  def signup_path
    recording_studio_early_access.registrations_path
  end

  def early_access_screen_path
    recording_studio_admin_admin.screen_path("early_access_registrations")
  end

  def early_access_section_path
    recording_studio_admin_admin.section_path("early_access")
  end

  def turbo_headers
    { "Turbo-Frame" => RecordingStudioEarlyAccess::Signup::Component::FRAME_ID }
  end

  def make_user(email)
    User.find_or_create_by!(email: email) do |record|
      record.password = "Password123!"
      record.password_confirmation = "Password123!"
    end
  end

  def grant_site_admin!
    user = User.find_or_create_by!(email: "admin@admin.com") do |record|
      record.password = "Password"
      record.password_confirmation = "Password"
    end
    Current.actor = user
    admin_root = AdminRoot.find_or_create_by!(name: "Admin")
    recording = RecordingStudio.create_root_recording!(admin_root, actor: user)
    result = RecordingStudioAccessible.bootstrap_owner_access!(recording: recording, actor: user)
    raise result.error if result.respond_to?(:failure?) && result.failure?

    user
  end
end
