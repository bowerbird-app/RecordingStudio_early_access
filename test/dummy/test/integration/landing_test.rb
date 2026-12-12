# frozen_string_literal: true

require "test_helper"

class LandingTest < ActionDispatch::IntegrationTest
  setup do
    @configuration = RecordingStudioEarlyAccess.configuration
    @previous_enabled = @configuration.enabled
    @previous_landing = RecordingStudioEarlyAccess::Configuration::LANDING_DEFAULTS.keys.index_with do |name|
      @configuration.public_send(name)
    end
    @configuration.enabled = true
  end

  teardown do
    @configuration.enabled = @previous_enabled
    @previous_landing.each do |name, value|
      @configuration.public_send(:"#{name}=", value)
    end
  end

  test "the mounted landing page is public and shows the hero form and legal links" do
    get recording_studio_early_access.landing_path

    assert_response :success
    assert_equal "/recording_studio_early_access/", recording_studio_early_access.landing_path
    assert_equal recording_studio_early_access.landing_path, RecordingStudioEarlyAccess.landing_path
    assert_equal recording_studio_early_access.root_path, recording_studio_early_access.landing_path
    assert_includes response.body, "Get early access"
    assert_includes response.body, "Be among the first to get access when we launch."
    assert_includes response.body, "fp-hero-title"
    assert_includes response.body, "fp-text-pretty"
    assert_includes response.body, 'data-fp-page-layout-width="full"'
    assert_includes response.body, 'data-flat-pack-layout-background="true"'
    assert_includes response.body, "early_access/hero"
    assert_includes response.body, 'placeholder="Email address"'
    assert_match(/name="card"[^>]*value="false"/, response.body)
    refute_includes response.body, "fp-card"
    refute_includes response.body, "fp-heading"
    assert_includes response.body, 'href="/privacy"'
    assert_includes response.body, "Privacy Statement"
    assert_includes response.body, 'href="/terms"'
    assert_includes response.body, "Terms &amp; Conditions"
    assert_includes response.body, "<footer"
    assert_select "footer.fp-on-backdrop nav"
    assert_select ".fp-on-backdrop .fp-hero-title"
    assert_select ".fp-on-backdrop input[name=email]", count: 0
    assert_select "input[name=email]"
    assert_includes response.body, "recording_studio_early_access/success_controller"
    assert_includes response.body, "data-early-access-brand"
    assert_includes response.body, "early_access/mark"
    assert_includes response.body, "Bowerbird"
    assert_includes response.body, 'alt=""'
  end

  test "a host proc supplies the logo and the name" do
    @configuration.landing_site_logo = -> { "/marks#{main_app.privacy_path}.svg" }
    @configuration.landing_site_name = -> { "Named at #{main_app.privacy_path}" }

    get RecordingStudioEarlyAccess.landing_path

    assert_response :success
    assert_includes response.body, 'src="/marks/privacy.svg"'
    assert_includes response.body, "Named at /privacy"
  end

  test "without a logo or a name the top left stays empty" do
    @configuration.landing_site_logo = nil
    @configuration.landing_site_name = nil

    get recording_studio_early_access.landing_path

    assert_response :success
    assert_includes response.body, "Get early access"
    refute_includes response.body, "data-early-access-brand"
    refute_includes response.body, "Bowerbird"
    refute_includes response.body, "early_access/mark"
  end

  test "a host proc is evaluated in the view" do
    @configuration.landing_subtitle = -> { "Write-up lives at #{main_app.privacy_path}" }
    @configuration.landing_success_title = -> { "Joined via #{main_app.privacy_path}" }

    get RecordingStudioEarlyAccess.landing_path

    assert_response :success
    assert_includes response.body, "Write-up lives at /privacy"
    assert_includes response.body, "Joined via /privacy"
  end

  test "without a background image or legal urls the page stays on the default surface" do
    @configuration.landing_background_image = nil
    @configuration.landing_privacy_url = nil
    @configuration.landing_terms_url = nil
    @configuration.landing_title = "Join the list"

    get recording_studio_early_access.root_path

    assert_response :success
    assert_includes response.body, "Join the list"
    refute_includes response.body, "data-flat-pack-layout-background"
    refute_includes response.body, "early_access/hero"
    refute_includes response.body, "<footer"
    refute_includes response.body, "<nav"
  end

  test "a disabled collection hides the form and still renders the page" do
    @configuration.enabled = false

    get recording_studio_early_access.landing_path

    assert_response :success
    assert_includes response.body, "Be among the first to get access when we launch."
    refute_includes response.body, 'placeholder="Email address"'
    refute_includes response.body, "<form"
  end

  test "submitting an email on the landing page shows the success message" do
    email = "landing-#{SecureRandom.hex(3)}@example.com"

    post recording_studio_early_access.registrations_path, params: {
      email: email,
      heading: "",
      description: "",
      button_text: "Get early access",
      success_message: RecordingStudioEarlyAccess::Signup::Component::DEFAULT_SUCCESS,
      card: "false"
    }, headers: { "Turbo-Frame" => RecordingStudioEarlyAccess::Signup::Component::FRAME_ID }

    assert_response :success
    assert_includes response.body, "You&#39;re on the list"
    assert_includes response.body, "turbo-frame"
    assert_includes response.body, "<form"
    assert_includes response.body, 'role="dialog"'
    assert_includes response.body, 'placeholder="Email address"'
    assert_includes response.body, ">Done</span>"
    refute_includes response.body, "fp-card"
    refute_includes response.body, "fp-on-backdrop"
    refute_includes response.body, email
    assert RecordingStudioEarlyAccess::Registration.exists?(email: email)
  end

  test "sample privacy and terms pages are public" do
    get privacy_path

    assert_response :success
    assert_includes response.body, "Privacy Statement"

    get terms_path

    assert_response :success
    assert_includes response.body, "Joining the list stores one email address."
  end
end
