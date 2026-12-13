# frozen_string_literal: true

require "test_helper"

class LandingVideoComponentTest < ViewComponent::TestCase
  YOUTUBE = "https://www.youtube.com/watch?v=dQw4w9WgXcQ"
  VIMEO = "https://vimeo.com/123456789"
  MODAL = RecordingStudioEarlyAccess::Landing::Component::VIDEO_MODAL_ID
  CONTROLLER = RecordingStudioEarlyAccess::Landing::Component::VIDEO_CONTROLLER

  test "a blank video url leaves the landing page without a play button or modal" do
    render_inline RecordingStudioEarlyAccess::Landing::Component.new(video_url: nil)

    refute_includes rendered_content, "Watch video"
    refute_includes rendered_content, CONTROLLER
    refute_includes rendered_content, MODAL
    refute_includes rendered_content, "<iframe"
    refute_includes rendered_content, "<video"
    assert_includes rendered_content, "-my-[var(--page-layout-padding-block,0px)]"
  end

  test "a youtube url keeps the iframe inside a template until the modal opens" do
    render_inline RecordingStudioEarlyAccess::Landing::Component.new(video_url: YOUTUBE)

    assert_includes rendered_content, ">Watch video<"
    assert_includes rendered_content, 'data-fp-style="ghost"'
    assert_operator rendered_content.index(">Watch video<"), :<, rendered_content.index(">Get early access<")
    assert_includes rendered_content, %(data-modal-id="#{MODAL}")
    assert_includes rendered_content, "max-w-4xl"
    assert_includes rendered_content, CONTROLLER
    assert_includes rendered_content, "flat-pack--modal"
    assert_includes rendered_content, "flat-pack:modal-opened-&gt;#{CONTROLLER}#mount"
    assert_includes rendered_content, "flat-pack:modal-closed-&gt;#{CONTROLLER}#teardown"
    assert_includes rendered_content, "keydown.esc-&gt;flat-pack--modal#close"
    assert_includes rendered_content, "youtube-nocookie.com/embed/dQw4w9WgXcQ"
    assert_includes rendered_content, "recording-studio-external-embed"
    assert_includes rendered_content, %(data-#{CONTROLLER}-target="template")
    assert_includes rendered_content, %(data-#{CONTROLLER}-target="stage")
    assert_includes rendered_content, 'class="sr-only"'
    refute_includes outside_templates(rendered_content), "<iframe"
    refute_includes rendered_content, "<video"
  end

  test "a vimeo url uses the embed helper and does not call the network" do
    with_quiet_oembed do
      render_inline RecordingStudioEarlyAccess::Landing::Component.new(
        video_url: VIMEO,
        video_title: "A short walkthrough"
      )
    end

    assert_includes rendered_content, "player.vimeo.com/video/123456789"
    assert_includes rendered_content, "A short walkthrough"
    refute_includes rendered_content, 'class="sr-only"'
    refute_includes outside_templates(rendered_content), "<iframe"
  end

  test "a direct mp4 or webm url renders a browser player inside the template" do
    render_inline RecordingStudioEarlyAccess::Landing::Component.new(
      video_url: "https://cdn.example.com/intro.mp4",
      video_button_text: "Play the film"
    )

    assert_includes rendered_content, ">Play the film<"
    assert_includes rendered_content, 'src="https://cdn.example.com/intro.mp4"'
    assert_includes rendered_content, "controls"
    assert_includes rendered_content, "playsinline"
    assert_includes rendered_content, 'preload="none"'
    assert_includes rendered_content, "aspect-[16/9]"
    assert_includes rendered_content, 'aria-label="Play the film"'
    refute_includes rendered_content, "<iframe"
    refute_includes outside_templates(rendered_content), "<video"

    render_inline RecordingStudioEarlyAccess::Landing::Component.new(video_url: "/media/intro.webm")

    assert_includes rendered_content, 'src="/media/intro.webm"'
    refute_includes outside_templates(rendered_content), "<video"
  end

  test "an unrecognized url and an explicit nil override omit the player" do
    render_inline RecordingStudioEarlyAccess::Landing::Component.new(
      video_url: "javascript:alert(1).mp4"
    )

    refute_includes rendered_content, CONTROLLER
    refute_includes rendered_content, "<video"

    RecordingStudioEarlyAccess.configuration.landing_video_url = YOUTUBE
    render_inline RecordingStudioEarlyAccess::Landing::Component.new(video_url: nil)

    refute_includes rendered_content, CONTROLLER
  ensure
    RecordingStudioEarlyAccess.configuration.landing_video_url = nil
  end

  test "a video url proc passed to the component runs in the view" do
    render_inline RecordingStudioEarlyAccess::Landing::Component.new(
      video_url: -> { "https://cdn.example.com#{privacy_path}.mp4" }
    )

    assert_includes rendered_content, 'src="https://cdn.example.com/privacy.mp4"'
  end

  private

  def outside_templates(html)
    html.gsub(%r{<template\b[^>]*>.*?</template>}m, "")
  end

  def with_quiet_oembed
    configuration = RecordingStudio::ExternalEmbed.configuration
    previous = configuration.resolver
    configuration.resolver = ->(*) { [] }
    yield
  ensure
    configuration.resolver = previous
  end
end
