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
    component = RecordingStudioEarlyAccess::Landing::Component.new(video_url: YOUTUBE)
    render_inline component

    assert component.player.embed?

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
    assert_includes rendered_content, %(data-#{CONTROLLER}-target="desktop")
    refute_includes rendered_content, %(data-#{CONTROLLER}-target="mobile")
    assert_includes rendered_content, "turbo:before-cache@document-&gt;#{CONTROLLER}#teardown"
    assert_includes rendered_content, %(data-#{CONTROLLER}-target="stage")
    assert_includes rendered_content, %(aria-labelledby="#{MODAL}-title")
    assert_includes rendered_content, %(id="#{MODAL}-title" class="sr-only">Watch video</h2>)
    refute_includes rendered_content, "p-[var(--modal-padding)]"
    refute_includes rendered_content, "flat-pack-modal__header"
    refute_includes outside_templates(rendered_content), "<iframe"
    refute_includes rendered_content, "<video"
  end

  test "a vimeo url uses the embed helper and does not call the network" do
    with_quiet_oembed do
      render_inline RecordingStudioEarlyAccess::Landing::Component.new(video_url: VIMEO)
    end

    assert_includes rendered_content, "player.vimeo.com/video/123456789"
    assert_includes rendered_content, %(id="#{MODAL}-title" class="sr-only">Watch video</h2>)
    refute_includes outside_templates(rendered_content), "<iframe"
  end

  test "a passed video title is ignored and the dialog is named by the button" do
    assert_deprecated(/play button text/, RecordingStudioEarlyAccess.deprecator) do
      render_inline RecordingStudioEarlyAccess::Landing::Component.new(
        video_url: YOUTUBE,
        video_title: "A short walkthrough",
        video_button_text: "Play the film"
      )
    end

    refute_includes rendered_content, "A short walkthrough"
    assert_includes rendered_content, ">Play the film<"
    assert_includes rendered_content, %(id="#{MODAL}-title" class="sr-only">Play the film</h2>)
    refute_includes rendered_content, "p-[var(--modal-padding)]"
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
    assert_includes rendered_content, "aspect-[16/9]"
    refute_includes rendered_content, "aspect-[9/16]"
  end

  test "distinct videos render a desktop template and a mobile template" do
    render_inline RecordingStudioEarlyAccess::Landing::Component.new(
      video_url: YOUTUBE,
      mobile_video_url: "https://cdn.example.com/tall.mp4"
    )

    desktop = template_markup("desktop")
    mobile = template_markup("mobile")

    assert_includes desktop, "youtube-nocookie.com/embed/dQw4w9WgXcQ"
    refute_includes desktop, "max-width:"
    refute_includes desktop, "tall.mp4"
    assert_includes mobile, 'src="https://cdn.example.com/tall.mp4"'
    assert_includes mobile, "aspect-[9/16]"
    assert_includes mobile, "mx-auto w-full"
    assert_includes mobile, "max-width: calc(75svh * 9 / 16)"
    refute_includes outside_templates(rendered_content), "<iframe"
    refute_includes outside_templates(rendered_content), "<video"
  end

  test "the same video url renders one template" do
    render_inline RecordingStudioEarlyAccess::Landing::Component.new(
      video_url: "/media/intro.mp4",
      mobile_video_url: "/media/intro.mp4"
    )

    assert_equal 1, rendered_content.scan("<template").size
    assert_includes rendered_content, %(data-#{CONTROLLER}-target="desktop")
    refute_includes rendered_content, %(data-#{CONTROLLER}-target="mobile")
    assert_includes rendered_content, "aspect-[16/9]"
    refute_includes rendered_content, "aspect-[9/16]"
  end

  test "a mobile video is used on its own and a rejected mobile url is ignored" do
    render_inline RecordingStudioEarlyAccess::Landing::Component.new(
      video_url: nil,
      mobile_video_url: "/media/tall.webm"
    )

    assert_includes rendered_content, ">Watch video<"
    assert_includes template_markup("mobile"), 'src="/media/tall.webm"'
    assert_includes template_markup("mobile"), "aspect-[9/16]"
    refute_includes rendered_content, %(data-#{CONTROLLER}-target="desktop")

    render_inline RecordingStudioEarlyAccess::Landing::Component.new(
      video_url: YOUTUBE,
      mobile_video_url: "javascript:alert(1)"
    )

    assert_includes rendered_content, %(data-#{CONTROLLER}-target="desktop")
    refute_includes rendered_content, %(data-#{CONTROLLER}-target="mobile")
    refute_includes rendered_content, "aspect-[9/16]"
  end

  test "a mobile video keyword replaces the configured url and a proc runs in the view" do
    RecordingStudioEarlyAccess.configuration.landing_video_url = "/media/from-config.mp4"
    RecordingStudioEarlyAccess.configuration.landing_mobile_video_url = "/media/mobile-config.mp4"
    render_inline RecordingStudioEarlyAccess::Landing::Component.new(
      video_url: nil,
      mobile_video_url: -> { "https://cdn.example.com#{privacy_path}.webm" }
    )

    refute_includes rendered_content, "from-config.mp4"
    refute_includes rendered_content, "mobile-config.mp4"
    assert_includes rendered_content, ">Watch video<"
    assert_includes template_markup("mobile"), 'src="https://cdn.example.com/privacy.webm"'
    assert_includes template_markup("mobile"), "aspect-[9/16]"
  ensure
    RecordingStudioEarlyAccess.configuration.landing_video_url = nil
    RecordingStudioEarlyAccess.configuration.landing_mobile_video_url = nil
  end

  test "a portrait embed is capped to its own ratio" do
    with_vimeo_dimensions(1080, 1350) do
      render_inline RecordingStudioEarlyAccess::Landing::Component.new(
        video_url: "https://vimeo.com/987654321"
      )
    end

    desktop = template_markup("desktop")
    assert_includes desktop, "player.vimeo.com/video/987654321"
    assert_includes desktop, "aspect-ratio:4 / 5"
    assert_includes desktop, "max-width: calc(75svh * 4 / 5)"
    assert_includes desktop, "mx-auto w-full"
    refute_includes rendered_content, %(data-#{CONTROLLER}-target="mobile")
  end

  private

  def outside_templates(html)
    html.gsub(%r{<template\b[^>]*>.*?</template>}m, "")
  end

  def template_markup(target)
    rendered_content[/ <template\b[^>]*target="#{target}"[^>]*>(.*?)<\/template>/m, 1].to_s
  end

  def with_vimeo_dimensions(width, height)
    configuration = RecordingStudio::ExternalEmbed.configuration
    previous = configuration.http
    body = {
      "type" => "video",
      "title" => "Portrait",
      "width" => width,
      "height" => height
    }.to_json
    configuration.http = ->(*) { [ 200, body ] }
    yield
  ensure
    configuration.http = previous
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
