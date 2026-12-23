# frozen_string_literal: true

require "test_helper"
require "active_support/testing/deprecation"

class ConfigurationTest < Minitest::Test
  include ActiveSupport::Testing::Deprecation

  def setup
    @configuration = RecordingStudioEarlyAccess::Configuration.new
  end

  def test_merge_updates_known_attributes
    @configuration.merge!(enabled: false)

    assert_equal false, @configuration.enabled
  end

  def test_merge_ignores_unknown_keys
    @configuration.merge!(unknown_key: "ignored", enabled: false)

    refute_respond_to @configuration, :unknown_key
    assert_equal false, @configuration.enabled
  end

  def test_merge_with_non_enumerable_is_noop
    @configuration.merge!(nil)

    assert_equal true, @configuration.enabled
  end

  def test_initialize_enables_collection_and_keeps_hooks
    configuration = RecordingStudioEarlyAccess::Configuration.new

    assert_equal true, configuration.enabled
    assert_instance_of RecordingStudio::Hooks, configuration.hooks
  end

  def test_merge_accepts_string_keys
    @configuration.merge!("enabled" => false)

    assert_equal false, @configuration.enabled
  end

  def test_to_h_reports_registered_hook_counts
    @configuration.hooks.before_initialize { nil }
    @configuration.hooks.before_initialize { nil }
    @configuration.hooks.after_service { nil }

    result = @configuration.to_h

    assert_equal true, result.fetch(:enabled)
    assert_equal 2, result.fetch(:hooks_registered).fetch(:before_initialize)
    assert_equal 1, result.fetch(:hooks_registered).fetch(:after_service)
  end

  def test_configure_without_block_is_safe
    RecordingStudioEarlyAccess.configure

    assert_kind_of RecordingStudioEarlyAccess::Configuration, RecordingStudioEarlyAccess.configuration
  end

  def test_landing_defaults
    assert_equal "Get early access", @configuration.landing_title
    assert_equal "Be among the first to get access when we launch.", @configuration.landing_subtitle
    assert_equal "/assets/recording_studio_early_access/hero.jpg",
                 resolve_background(@configuration.landing_background_image)
    assert_equal "Get early access", @configuration.landing_button_text
    assert_equal "You're on the list", @configuration.landing_success_title
    assert_equal "We'll send you updates and let you know when early access becomes available.",
                 @configuration.landing_success_message
    assert_nil @configuration.landing_privacy_url
    assert_equal "Privacy Statement", @configuration.landing_privacy_label
    assert_nil @configuration.landing_terms_url
    assert_equal "Terms & Conditions", @configuration.landing_terms_label
    assert_equal [], @configuration.landing_footer_links
    assert_nil @configuration.landing_seo_title
    assert_nil @configuration.landing_seo_description
    assert_nil @configuration.landing_video_url
    assert_nil @configuration.landing_mobile_video_url
    assert_equal "Watch video", @configuration.landing_video_button_text
    refute_respond_to @configuration, :landing_video_title
    refute_includes @configuration.to_h, :landing_video_title
  end

  def test_landing_video_title_setter_warns_and_stores_nothing
    assert_deprecated(/play button text/, RecordingStudioEarlyAccess.deprecator) do
      @configuration.landing_video_title = "A short walkthrough"
    end

    refute_respond_to @configuration, :landing_video_title
    refute_includes @configuration.to_h, :landing_video_title

    assert_deprecated(/play button text/, RecordingStudioEarlyAccess.deprecator) do
      @configuration.merge!(landing_video_title: "Still ignored", "landing_video_title" => "Also ignored")
    end

    refute_includes @configuration.to_h, :landing_video_title
  end

  def test_merge_updates_landing_copy
    @configuration.merge!(landing_title: "Join the list", "landing_privacy_url" => "/privacy")

    assert_equal "Join the list", @configuration.landing_title
    assert_equal "/privacy", @configuration.landing_privacy_url
  end

  def test_resolve_returns_a_string_and_runs_a_proc_in_the_given_view
    @configuration.landing_privacy_url = "/privacy"
    view = Object.new
    view.define_singleton_method(:privacy_path) { "/from-the-view" }

    assert_equal "/privacy", @configuration.resolve(:landing_privacy_url, view)

    @configuration.landing_terms_url = -> { privacy_path }
    @configuration.landing_success_title = -> { "List for #{privacy_path}" }

    assert_equal "/from-the-view", @configuration.resolve(:landing_terms_url, view)
    assert_equal "List for /from-the-view", @configuration.resolve(:landing_success_title, view)
  end

  def test_to_h_includes_landing_settings
    result = @configuration.to_h

    assert_equal "Get early access", result.fetch(:landing_title)
    assert_equal "/assets/recording_studio_early_access/hero.jpg",
                 resolve_background(result.fetch(:landing_background_image))
    assert_equal "Privacy Statement", result.fetch(:landing_privacy_label)
    assert_equal [], result.fetch(:landing_footer_links)
    assert_nil result.fetch(:landing_seo_title)
    assert_nil result.fetch(:landing_seo_description)
  end

  def test_landing_seo_copy_accepts_a_string_a_proc_or_nil
    view = Object.new
    view.define_singleton_method(:privacy_path) { "/privacy" }

    assert_nil @configuration.resolve(:landing_seo_title, view)
    assert_nil @configuration.resolve(:landing_seo_description, view)

    @configuration.landing_seo_title = "Join the list"
    @configuration.landing_seo_description = "We will write when it opens."
    assert_equal "Join the list", @configuration.resolve(:landing_seo_title, view)
    assert_equal "We will write when it opens.", @configuration.resolve(:landing_seo_description, view)

    @configuration.landing_seo_title = -> { "List at #{privacy_path}" }
    @configuration.landing_seo_description = -> { "Read #{privacy_path}" }
    assert_equal "List at /privacy", @configuration.resolve(:landing_seo_title, view)
    assert_equal "Read /privacy", @configuration.resolve(:landing_seo_description, view)

    @configuration.landing_seo_title = nil
    @configuration.landing_seo_description = nil
    assert_nil @configuration.resolve(:landing_seo_title, view)
    assert_nil @configuration.resolve(:landing_seo_description, view)
  end

  def test_landing_footer_links_store_hashes_with_string_or_symbol_keys
    view = Object.new
    @configuration.landing_footer_links = [
      { label: "Help", url: "/help" },
      { "label" => "Press Center", "url" => "/press" }
    ]

    stored = @configuration.resolve(:landing_footer_links, view)
    assert_equal "Help", stored.first[:label]
    assert_equal "/help", stored.first[:url]
    assert_equal "Press Center", stored.last["label"]
    assert_equal "/press", stored.last["url"]
  end

  def test_mobile_video_url_accepts_a_string_a_proc_or_nil
    view = Object.new
    view.define_singleton_method(:privacy_path) { "/privacy" }

    assert_nil @configuration.resolve(:landing_mobile_video_url, view)

    @configuration.landing_mobile_video_url = "https://cdn.example.com/tall.mp4"
    assert_equal "https://cdn.example.com/tall.mp4", @configuration.resolve(:landing_mobile_video_url, view)

    @configuration.landing_mobile_video_url = -> { "#{privacy_path}.mp4" }
    assert_equal "/privacy.mp4", @configuration.resolve(:landing_mobile_video_url, view)

    @configuration.landing_mobile_video_url = nil
    assert_nil @configuration.resolve(:landing_mobile_video_url, view)
  end

  def test_background_image_accepts_a_string_a_proc_or_nil
    view = Object.new
    view.define_singleton_method(:privacy_path) { "/privacy" }

    @configuration.landing_background_image = "brand/sky.jpg"
    assert_equal "brand/sky.jpg", @configuration.resolve(:landing_background_image, view)

    @configuration.landing_background_image = -> { privacy_path }
    assert_equal "/privacy", @configuration.resolve(:landing_background_image, view)

    @configuration.landing_background_image = nil
    assert_nil @configuration.resolve(:landing_background_image, view)
  end

  def resolve_background(image)
    view = Object.new
    view.define_singleton_method(:asset_path) { |path| "/assets/#{path}" }
    view.instance_exec(&image)
  end

  def test_enabled_predicate_reads_configuration
    previous = RecordingStudioEarlyAccess.configuration.enabled
    RecordingStudioEarlyAccess.configuration.enabled = false

    refute RecordingStudioEarlyAccess.enabled?
  ensure
    RecordingStudioEarlyAccess.configuration.enabled = previous
  end
end
