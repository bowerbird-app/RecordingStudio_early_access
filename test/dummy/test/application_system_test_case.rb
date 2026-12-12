# frozen_string_literal: true

require "test_helper"

# Chrome 158 rejects Storage.clearDataForOrigin with origin "*".
# Capybara 3.40.0 still sends that wildcard at the end of reset!.
module ChromeStorageReset
  private

  def execute_cdp(cmd, params = {})
    return super unless wildcard_storage_clear?(cmd, params)

    super
  rescue Selenium::WebDriver::Error::InvalidArgumentError
    clear_storage_without_wildcard(params)
  end

  def wildcard_storage_clear?(cmd, params)
    cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"
  end

  def clear_storage_without_wildcard(params)
    execute_cdp("Network.clearBrowserCookies")
    return unless params[:storageTypes].to_s.include?("local_storage")

    origin = storage_reset_origin
    return if origin.nil?

    execute_cdp("Storage.clearDataForOrigin", origin: origin, storageTypes: "local_storage")
  end

  def storage_reset_origin
    url = Capybara.current_session.server&.base_url
    return if url.nil? || url.empty?

    uri = URI.parse(url)
    return unless uri.is_a?(URI::HTTP)

    "#{uri.scheme}://#{uri.host}:#{uri.port}"
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeStorageReset)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [1280, 800] do |options|
    options.add_argument("--no-sandbox")
    options.add_argument("--disable-dev-shm-usage")
    options.add_argument("--disable-gpu")
  end
end
