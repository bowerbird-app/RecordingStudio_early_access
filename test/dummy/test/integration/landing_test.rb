# frozen_string_literal: true

require "test_helper"

class LandingTest < ActionDispatch::IntegrationTest
  setup do
    @configuration = RecordingStudioEarlyAccess.configuration
    @previous_enabled = @configuration.enabled
    @previous_landing = RecordingStudioEarlyAccess::Configuration::LANDING_DEFAULTS.keys.index_with do |name|
      @configuration.public_send(name)
    end
    @seo_head_tags_defined = ActionView::Base.method_defined?(:seo_head_tags)
    @configuration.enabled = true
  end

  teardown do
    @configuration.enabled = @previous_enabled
    @previous_landing.each do |name, value|
      @configuration.public_send(:"#{name}=", value)
    end
    remove_seo_head_tags_helper unless @seo_head_tags_defined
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
    assert_includes response.body, "recording_studio_early_access/hero"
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
    assert_includes response.body, "recording_studio_early_access/landing_video_controller"
    refute_includes response.body, "recording-studio-early-access--landing-video"
    refute_includes response.body, "Watch video"
    refute_includes response.body, "data-early-access-brand"
  end

  test "the bundled hero is served from the engine" do
    image_root = RecordingStudioEarlyAccess::Engine.root.join("app/assets/images")
    paths = Rails.application.config.assets.paths.map { |path| Pathname(path).expand_path }

    assert_includes paths, image_root

    get recording_studio_early_access.landing_path

    assert_response :success
    src = response.body[/src="([^"]*recording_studio_early_access\/hero[^"]*)"/, 1]
    assert src

    get src

    assert_response :success
    assert_equal "image/jpeg", response.media_type
    assert_operator response.body.bytesize, :>, 0
  end

  test "a configured video url renders the play button and keeps the player in a template" do
    @configuration.landing_video_url = "https://www.youtube.com/watch?v=dQw4w9WgXcQ"
    assert_deprecated(/play button text/, RecordingStudioEarlyAccess.deprecator) do
      @configuration.landing_video_title = "A short walkthrough"
    end

    get recording_studio_early_access.landing_path

    assert_response :success
    assert_includes response.body, "Watch video"
    refute_includes response.body, "A short walkthrough"
    assert_includes response.body, 'id="recording_studio_early_access_video-title" class="sr-only">Watch video</h2>'
    refute_includes response.body, "p-[var(--modal-padding)]"
    assert_includes response.body, "recording-studio-early-access--landing-video"
    assert_includes response.body, "flat-pack:modal-opened"
    assert_includes response.body, "flat-pack:modal-closed"
    assert_includes response.body, "youtube-nocookie.com/embed/dQw4w9WgXcQ"
    refute_includes response.body.gsub(%r{<template\b[^>]*>.*?</template>}m, ""), "<iframe"
  end

  test "desktop and mobile videos render two templates and one player is enough" do
    @configuration.landing_video_url = "https://www.youtube.com/watch?v=dQw4w9WgXcQ"
    @configuration.landing_mobile_video_url = "https://cdn.example.com/tall.mp4"

    get recording_studio_early_access.landing_path

    assert_response :success
    assert_includes response.body, "Watch video"
    assert_includes response.body, 'target="desktop"'
    assert_includes response.body, 'target="mobile"'
    assert_includes response.body, "youtube-nocookie.com/embed/dQw4w9WgXcQ"
    assert_includes response.body, 'src="https://cdn.example.com/tall.mp4"'
    assert_includes response.body, "aspect-[9/16]"
    assert_includes response.body, "max-width: calc(75svh * 9 / 16)"
    refute_includes response.body.gsub(%r{<template\b[^>]*>.*?</template>}m, ""), "<iframe"
    refute_includes response.body.gsub(%r{<template\b[^>]*>.*?</template>}m, ""), "<video"

    @configuration.landing_video_url = nil
    @configuration.landing_mobile_video_url = -> { "https://cdn.example.com#{main_app.privacy_path}.webm" }

    get recording_studio_early_access.landing_path

    assert_includes response.body, "Watch video"
    assert_includes response.body, 'target="mobile"'
    refute_includes response.body, 'target="desktop"'
    assert_includes response.body, 'src="https://cdn.example.com/privacy.webm"'

    @configuration.landing_video_url = "https://www.youtube.com/watch?v=dQw4w9WgXcQ"
    @configuration.landing_mobile_video_url = "javascript:alert(1)"

    get recording_studio_early_access.landing_path

    assert_includes response.body, 'target="desktop"'
    refute_includes response.body, 'target="mobile"'
    refute_includes response.body, "javascript:alert"
  end

  test "an invalid video url leaves the landing page unchanged" do
    @configuration.landing_video_url = "javascript:alert(1)"

    get recording_studio_early_access.landing_path

    assert_response :success
    refute_includes response.body, "Watch video"
    refute_includes response.body, "recording-studio-early-access--landing-video"
  end

  test "a host proc is evaluated in the view" do
    @configuration.landing_subtitle = -> { "Write-up lives at #{main_app.privacy_path}" }
    @configuration.landing_success_title = -> { "Joined via #{main_app.privacy_path}" }
    @configuration.landing_video_url = -> { "https://cdn.example.com#{main_app.privacy_path}.mp4" }

    get RecordingStudioEarlyAccess.landing_path

    assert_response :success
    assert_includes response.body, "Write-up lives at /privacy"
    assert_includes response.body, "Joined via /privacy"
    assert_includes response.body, 'src="https://cdn.example.com/privacy.mp4"'
    refute_includes response.body.gsub(%r{<template\b[^>]*>.*?</template>}m, ""), "<video"
  end

  test "without a background image or legal urls the page stays on the default surface" do
    @configuration.landing_background_image = nil
    @configuration.landing_privacy_url = nil
    @configuration.landing_terms_url = nil
    @configuration.landing_footer_links = []
    @configuration.landing_title = "Join the list"

    get recording_studio_early_access.root_path

    assert_response :success
    assert_includes response.body, "Join the list"
    refute_includes response.body, "data-flat-pack-layout-background"
    refute_includes response.body, "recording_studio_early_access/hero"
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

  test "configured footer links render with legal links" do
    @configuration.landing_footer_links = [
      { label: "Help", url: -> { main_app.help_path } },
      { "label" => "Press Center", "url" => -> { main_app.press_path } }
    ]

    get recording_studio_early_access.landing_path

    assert_response :success
    assert_select "footer nav[aria-label=Footer] a[href=?]", "/help", text: "Help"
    assert_select "footer nav[aria-label=Footer] a[href=?]", "/press", text: "Press Center"
    assert_select "footer nav[aria-label=Legal] a[href=?]", "/privacy"
    assert_select "footer nav[aria-label=Legal] a[href=?]", "/terms"
  end

  test "seo head tags fill the document title when the helper and seo copy are present" do
    calls = []
    define_seo_head_tags_helper(calls)
    @configuration.landing_seo_title = "Join the early access list"
    @configuration.landing_seo_description = -> { "Write-ups live at #{main_app.privacy_path}" }

    get recording_studio_early_access.landing_path

    assert_response :success
    assert_equal 1, calls.size
    assert_equal "/", calls.first[:canonical_url]
    assert_equal "Join the early access list", calls.first[:title]
    assert_equal "Write-ups live at /privacy", calls.first[:description]
    assert_select "title", text: "Join the early access list"
    assert_select "meta[name=description][content=?]", "Write-ups live at /privacy"
  end

  test "blank seo copy emits no extra head tags even when the helper is present" do
    calls = []
    define_seo_head_tags_helper(calls)
    @configuration.landing_seo_title = nil
    @configuration.landing_seo_description = "  "

    get recording_studio_early_access.landing_path

    assert_response :success
    assert_empty calls
    refute_includes response.body, 'rel="canonical"'
    refute_includes response.body, 'name="robots"'
  end

  test "seo copy emits nothing extra when seo_head_tags is absent" do
    @configuration.landing_seo_title = "Join the early access list"
    @configuration.landing_seo_description = "We will write when it opens."

    get recording_studio_early_access.landing_path

    assert_response :success
    refute ActionView::Base.method_defined?(:seo_head_tags)
    refute_includes response.body, 'rel="canonical"'
    refute_includes response.body, "Join the early access list"
    assert_select "title", text: "Early access"
  end

  test "sample privacy and terms pages are public" do
    get privacy_path

    assert_response :success
    assert_includes response.body, "Privacy Statement"

    get terms_path

    assert_response :success
    assert_includes response.body, "Joining the list stores one email address."
  end

  private

  def define_seo_head_tags_helper(calls)
    ActionView::Base.define_method(:seo_head_tags) do |canonical_url:, title: nil, description: nil, **|
      calls << { canonical_url: canonical_url, title: title, description: description }
      content_for(:document_title, title) if title.present?
      content_for(:seo_description, description) if description.present?
      "".html_safe
    end
  end

  def remove_seo_head_tags_helper
    return unless ActionView::Base.method_defined?(:seo_head_tags)

    ActionView::Base.remove_method(:seo_head_tags)
  end
end
