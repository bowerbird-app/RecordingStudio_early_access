# frozen_string_literal: true

require "test_helper"

class LandingVideoTest < Minitest::Test
  YOUTUBE = "https://www.youtube.com/watch?v=dQw4w9WgXcQ"
  VIMEO = "https://vimeo.com/123456789"

  def test_a_youtube_url_is_a_video_embed
    player = RecordingStudioEarlyAccess::LandingVideo.resolve(YOUTUBE)

    assert_instance_of RecordingStudioEarlyAccess::LandingVideo::Player, player
    assert player.embed?
    assert_equal :video, player.embed.content_type
    assert_equal "https://www.youtube-nocookie.com/embed/dQw4w9WgXcQ", player.embed.embed_url
    assert_nil player.url
  end

  def test_a_vimeo_url_is_a_video_embed_without_calling_the_network
    embed = with_quiet_oembed { RecordingStudioEarlyAccess::LandingVideo.resolve(VIMEO) }

    assert embed.embed?
    assert_equal :video, embed.embed.content_type
    assert_equal "https://player.vimeo.com/video/123456789", embed.embed.embed_url
  end

  def test_direct_http_and_site_paths_with_a_video_extension_are_files
    mp4 = RecordingStudioEarlyAccess::LandingVideo.resolve("https://cdn.example.com/intro.mp4?token=1")
    webm = RecordingStudioEarlyAccess::LandingVideo.resolve("/media/intro.webm")
    caps = RecordingStudioEarlyAccess::LandingVideo.resolve("http://cdn.example.com/intro.MP4")
    query = RecordingStudioEarlyAccess::LandingVideo.resolve("/media/intro.webm?v=1")

    assert_equal "https://cdn.example.com/intro.mp4?token=1", mp4.url
    refute mp4.embed?
    assert_equal "/media/intro.webm", webm.url
    assert_equal "http://cdn.example.com/intro.MP4", caps.url
    assert_equal "/media/intro.webm?v=1", query.url
  end

  def test_blank_unsafe_and_unrecognized_urls_render_nothing
    [
      nil,
      "",
      "   ",
      "javascript:alert(1)",
      "data:video/mp4,AAAA",
      "https://user:pass@cdn.example.com/intro.mp4",
      "https://cdn.example.com:8443/intro.mp4",
      "//cdn.example.com/intro.mp4",
      "/media/../secret.mp4",
      "https://example.com/page",
      "https://www.youtube.com/watch?v=short",
      "not a url",
      "https://cdn.example.com/#{'a' * 2100}.mp4",
      "https://cdn.example.com/intro\n.mp4",
      "https://cdn.example.com/intro\\clip.mp4",
      "http://[::1/intro.mp4"
    ].each do |url|
      assert_nil RecordingStudioEarlyAccess::LandingVideo.resolve(url), url.inspect
    end
  end

  def test_a_supported_embed_that_is_not_a_video_is_ignored
    image = Class.new do
      def supported? = true
      def content_type = :image
    end.new

    RecordingStudio::ExternalEmbed.stub(:resolve, image) do
      assert_nil RecordingStudioEarlyAccess::LandingVideo.resolve("https://example.com/photo.jpg")
    end
  end

  def test_frames_use_the_desktop_url_the_mobile_url_or_both
    wide = "https://cdn.example.com/wide.mp4"
    tall = "https://cdn.example.com/tall.webm"
    frames = RecordingStudioEarlyAccess::LandingVideo.frames(wide, tall)

    assert_equal %i[desktop mobile], frames.map(&:role)
    assert_equal Rational(16, 9), frames[0].ratio
    assert_equal Rational(9, 16), frames[1].ratio
    assert frames[0].shell?
    assert_equal "relative w-full aspect-[16/9]", frames[0].shell_class
    assert frames[1].portrait?
    assert frames[1].file?
    assert frames[1].shell?
    assert_equal "relative mx-auto w-full aspect-[9/16]", frames[1].shell_class
    assert_equal "max-width: calc(75svh * 9 / 16)", frames[1].cap_style

    wide_only = RecordingStudioEarlyAccess::LandingVideo.frames(wide, "javascript:alert(1)")
    assert_equal %i[desktop], wide_only.map(&:role)
    refute wide_only[0].portrait?

    tall_only = RecordingStudioEarlyAccess::LandingVideo.frames(nil, tall)
    assert_equal %i[mobile], tall_only.map(&:role)
    assert tall_only[0].portrait?

    same = RecordingStudioEarlyAccess::LandingVideo.frames(wide, "  #{wide}  ")
    assert_equal %i[desktop], same.map(&:role)
    refute same[0].portrait?

    assert_empty RecordingStudioEarlyAccess::LandingVideo.frames("", "not a url")
  end

  def test_a_portrait_embed_keeps_the_provider_ratio
    frames = RecordingStudioEarlyAccess::LandingVideo.frames(
      YOUTUBE,
      "https://www.youtube.com/shorts/dQw4w9WgXcQ"
    )

    assert_equal Rational(16, 9), frames[0].ratio
    refute frames[0].portrait?
    assert_equal Rational(9, 16), frames[1].ratio
    assert frames[1].portrait?
    refute frames[1].file?
    assert frames[1].shell?
    assert_equal "mx-auto w-full", frames[1].shell_class
    assert_equal "max-width: calc(75svh * 9 / 16)", frames[1].cap_style
    refute frames[0].shell?
  end

  def test_a_resolver_error_does_not_raise
    embed_class = RecordingStudio::ExternalEmbed
    embed_class.stub(:resolve, ->(*) { raise embed_class::Conflict, "catalog is frozen" }) do
      assert_nil RecordingStudioEarlyAccess::LandingVideo.resolve(YOUTUBE)
    end
  end

  private

  def with_quiet_oembed
    configuration = RecordingStudio::ExternalEmbed.configuration
    previous = configuration.resolver
    configuration.resolver = ->(*) { [] }
    yield
  ensure
    configuration.resolver = previous
  end
end
