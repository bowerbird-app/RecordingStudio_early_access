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
    html = Nokogiri::HTML.fragment(rendered_content)
    email = html.at_css('input[name="email"]')
    button = html.at_css('button[type="submit"]')
    assert_includes email["class"].to_s, "fp-control-size-lg"
    assert_includes email["class"].to_s, "px-[var(--control-padding-x-lg)]"
    assert_includes button["class"].to_s, "fp-control-size-lg"
    assert_includes button["class"].to_s, "py-[var(--control-padding-y-lg)]"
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

  test "the default success copy matches the signup form" do
    defaults = RecordingStudioEarlyAccess::Configuration::LANDING_DEFAULTS

    assert_equal RecordingStudioEarlyAccess::Signup::Component::DEFAULT_SUCCESS_TITLE,
                 defaults.fetch(:landing_success_title)
    assert_equal RecordingStudioEarlyAccess::Signup::Component::DEFAULT_SUCCESS,
                 defaults.fetch(:landing_success_message)
  end
end
