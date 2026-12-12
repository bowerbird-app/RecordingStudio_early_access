# frozen_string_literal: true

require "test_helper"
require_relative "application_system_test_case"

class ChromeStorageResetTest < ActiveSupport::TestCase
  class Driver
    prepend ChromeStorageReset

    attr_reader :calls

    def initialize(reject_wildcard:)
      @calls = []
      @reject_wildcard = reject_wildcard
    end

    def execute_cdp(cmd, params = {})
      @calls << [cmd, params]
      return unless @reject_wildcard && params[:origin] == "*"

      raise Selenium::WebDriver::Error::InvalidArgumentError, "invalid argument: * is not a valid URL"
    end
  end

  test "a rejected wildcard origin clears cookies and the app origin" do
    driver = Driver.new(reject_wildcard: true)
    driver.define_singleton_method(:storage_reset_origin) { "http://127.0.0.1:3999" }

    driver.send(
      :execute_cdp,
      "Storage.clearDataForOrigin",
      origin: "*",
      storageTypes: "cookies,local_storage"
    )

    assert_equal [
      ["Storage.clearDataForOrigin", { origin: "*", storageTypes: "cookies,local_storage" }],
      ["Network.clearBrowserCookies", {}],
      ["Storage.clearDataForOrigin", { origin: "http://127.0.0.1:3999", storageTypes: "local_storage" }]
    ], driver.calls
  end

  test "a rejected wildcard clears cookies only when local storage is left alone" do
    driver = Driver.new(reject_wildcard: true)

    driver.send(:execute_cdp, "Storage.clearDataForOrigin", origin: "*", storageTypes: "cookies")

    assert_equal [
      ["Storage.clearDataForOrigin", { origin: "*", storageTypes: "cookies" }],
      ["Network.clearBrowserCookies", {}]
    ], driver.calls
  end

  test "a rejected wildcard skips local storage when the app origin is unknown" do
    driver = Driver.new(reject_wildcard: true)
    driver.define_singleton_method(:storage_reset_origin) { nil }

    driver.send(
      :execute_cdp,
      "Storage.clearDataForOrigin",
      origin: "*",
      storageTypes: "cookies,local_storage"
    )

    assert_equal [
      ["Storage.clearDataForOrigin", { origin: "*", storageTypes: "cookies,local_storage" }],
      ["Network.clearBrowserCookies", {}]
    ], driver.calls
  end

  test "an accepted wildcard origin stays on the original clear" do
    driver = Driver.new(reject_wildcard: false)

    driver.send(
      :execute_cdp,
      "Storage.clearDataForOrigin",
      origin: "*",
      storageTypes: "cookies,local_storage"
    )

    assert_equal [
      ["Storage.clearDataForOrigin", { origin: "*", storageTypes: "cookies,local_storage" }]
    ], driver.calls
  end

  test "the app origin is the server scheme host and port" do
    driver = Driver.new(reject_wildcard: false)
    session = Struct.new(:server).new(Struct.new(:base_url).new("https://127.0.0.1:3999"))
    capybara = Capybara.singleton_class
    capybara.alias_method(:chrome_reset_test_original_session, :current_session)
    capybara.define_method(:current_session) { session }

    assert_equal "https://127.0.0.1:3999", driver.send(:storage_reset_origin)
  ensure
    if capybara&.method_defined?(:chrome_reset_test_original_session)
      capybara.alias_method(:current_session, :chrome_reset_test_original_session)
      capybara.remove_method(:chrome_reset_test_original_session)
    end
  end

  test "other devtools commands pass through" do
    driver = Driver.new(reject_wildcard: true)

    driver.send(:execute_cdp, "Network.clearBrowserCookies")

    assert_equal [["Network.clearBrowserCookies", {}]], driver.calls
  end
end
