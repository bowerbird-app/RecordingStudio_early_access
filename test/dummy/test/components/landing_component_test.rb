# frozen_string_literal: true

require "test_helper"

class LandingComponentTest < ViewComponent::TestCase
  test "explicit props replace configuration and omit a missing legal link" do
    render_inline RecordingStudioEarlyAccess::Landing::Component.new(
      title: "Join the list",
      subtitle: "We will write when it opens.",
      background_image: nil,
      button_text: "Join",
      success_title: "See you soon",
      success_message: "You are on the list.",
      privacy_url: "/privacy",
      privacy_label: "Privacy Statement",
      terms_url: nil,
      terms_label: "Terms & Conditions"
    )

    assert_includes rendered_content, "Join the list"
    assert_includes rendered_content, "We will write when it opens."
    assert_includes rendered_content, "fp-hero-title--xl"
    assert_includes rendered_content, "fp-text-pretty"
    assert_includes rendered_content, "text-[length:var(--text-xl)]"
    assert_includes rendered_content, "md:text-[length:var(--text-2xl)]"
    assert_includes rendered_content, "min-h-[calc(100svh-var(--top-nav-height,0px))]"
    assert_includes rendered_content, "-my-[var(--page-layout-padding-block,0px)]"
    refute_includes rendered_content, "-mb-[calc(2*var(--page-layout-padding-block)-var(--top-nav-height,0px))]"
    assert_includes rendered_content, "fp-on-backdrop"
    assert_includes rendered_content, "max-w-lg"
    assert_includes rendered_content, "sm:max-w-xl"
    assert_includes rendered_content, 'placeholder="Email address"'
    assert_includes rendered_content, ">Join<"
    assert_match(/name="success_title"[^>]*value="See you soon"/, rendered_content)
    assert_match(/name="card"[^>]*value="false"/, rendered_content)
    assert_includes rendered_content, "<footer"
    assert_includes rendered_content, 'href="/privacy"'
    assert_includes rendered_content, "Privacy Statement"
    refute_includes rendered_content, "Terms &amp; Conditions"
    refute_includes rendered_content, 'href="/terms"'
    refute_includes rendered_content, "fp-card"
    refute_includes rendered_content, "fp-heading"
  end

  test "a page with both legal urls renders the footer and neither url omits it" do
    render_inline RecordingStudioEarlyAccess::Landing::Component.new(
      privacy_url: "/privacy",
      terms_url: "/terms"
    )

    assert_includes rendered_content, "<footer"
    assert_includes rendered_content, 'aria-label="Legal"'
    assert_includes rendered_content, 'href="/privacy"'
    assert_includes rendered_content, 'href="/terms"'
    assert_includes rendered_content, "Terms &amp; Conditions"

    render_inline RecordingStudioEarlyAccess::Landing::Component.new(
      privacy_url: nil,
      terms_url: ""
    )

    refute_includes rendered_content, "<footer"
    refute_includes rendered_content, "<nav"
  end

  test "an unconfigured landing page renders no brand" do
    with_brand_config(nil, nil) do
      render_inline RecordingStudioEarlyAccess::Landing::Component.new
    end

    refute_includes rendered_content, "data-early-access-brand"
    refute_includes rendered_content, "<img"
  end

  test "configured logo and name render together and keyword overrides replace them" do
    with_brand_config("/from-config.svg", "From config") do
      render_inline RecordingStudioEarlyAccess::Landing::Component.new
    end

    assert_includes rendered_content, "data-early-access-brand"
    assert_includes rendered_content, 'src="/from-config.svg"'
    assert_includes rendered_content, "From config"
    assert_includes rendered_content, 'alt=""'

    with_brand_config("/from-config.svg", "From config") do
      render_inline RecordingStudioEarlyAccess::Landing::Component.new(
        site_logo: "/from-the-call.svg",
        site_name: "From the call"
      )
    end

    assert_includes rendered_content, 'src="/from-the-call.svg"'
    assert_includes rendered_content, "From the call"
    refute_includes rendered_content, "/from-config.svg"
    refute_includes rendered_content, "From config"
  end

  test "logo only and name only each render a single lockup" do
    render_inline RecordingStudioEarlyAccess::Landing::Component.new(
      site_logo: "/mark-only.svg",
      site_name: nil
    )

    assert_includes rendered_content, 'src="/mark-only.svg"'
    assert_includes rendered_content, 'alt="Site"'
    refute_includes rendered_content, "fp-type-body"

    render_inline RecordingStudioEarlyAccess::Landing::Component.new(
      site_logo: nil,
      site_name: "Name only"
    )

    assert_includes rendered_content, "Name only"
    assert_includes rendered_content, "fp-type-body"
    refute_includes rendered_content, "<img"
  end

  test "a brand slot replaces the logo and the name" do
    component = RecordingStudioEarlyAccess::Landing::Component.new(
      site_logo: "/hidden.svg",
      site_name: "Hidden name"
    )
    component.with_brand { "<span>Custom mark</span>".html_safe }

    render_inline component

    assert_includes rendered_content, "Custom mark"
    assert_includes rendered_content, "data-early-access-brand"
    refute_includes rendered_content, "Hidden name"
    refute_includes rendered_content, "/hidden.svg"
  end

  test "the default success copy matches the signup form" do
    defaults = RecordingStudioEarlyAccess::Configuration::LANDING_DEFAULTS

    assert_equal RecordingStudioEarlyAccess::Signup::Component::DEFAULT_SUCCESS_TITLE,
                 defaults.fetch(:landing_success_title)
    assert_equal RecordingStudioEarlyAccess::Signup::Component::DEFAULT_SUCCESS,
                 defaults.fetch(:landing_success_message)
    assert_nil defaults.fetch(:landing_site_logo)
    assert_nil defaults.fetch(:landing_site_name)
  end

  private

  def with_brand_config(logo, name)
    configuration = RecordingStudioEarlyAccess.configuration
    previous_logo = configuration.landing_site_logo
    previous_name = configuration.landing_site_name
    configuration.landing_site_logo = logo
    configuration.landing_site_name = name
    yield
  ensure
    configuration.landing_site_logo = previous_logo
    configuration.landing_site_name = previous_name
  end
end
