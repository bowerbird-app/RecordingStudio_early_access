# frozen_string_literal: true

require "test_helper"

class ConfigurationTest < Minitest::Test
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

  def test_enabled_predicate_reads_configuration
    previous = RecordingStudioEarlyAccess.configuration.enabled
    RecordingStudioEarlyAccess.configuration.enabled = false

    refute RecordingStudioEarlyAccess.enabled?
  ensure
    RecordingStudioEarlyAccess.configuration.enabled = previous
  end
end
