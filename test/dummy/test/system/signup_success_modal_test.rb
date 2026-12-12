# frozen_string_literal: true

require "application_system_test_case"
require "base64"

class SignupSuccessModalTest < ApplicationSystemTestCase
  setup do
    Rails.cache.clear
    @previous_enabled = RecordingStudioEarlyAccess.enabled?
    RecordingStudioEarlyAccess.configuration.enabled = true
  end

  teardown do
    RecordingStudioEarlyAccess.configuration.enabled = @previous_enabled
  end

  test "submitting an email on the landing page opens the dialog and Done closes it" do
    email = "modal-#{SecureRandom.hex(4)}@example.com"

    visit recording_studio_early_access.landing_path
    fill_in "Email address", with: email
    click_on "Get early access"

    assert_selector "[role='dialog']", visible: true
    within "[role='dialog']" do
      assert_text "You're on the list"
      assert_text "We'll send you updates and let you know when early access becomes available."
      assert_button "Done"
    end
    assert_field "Email address", with: ""

    colors = dialog_colors
    assert_not colors["inBackdrop"]
    assert colors["onBody"]
    assert_operator luminance(colors["title"]), :<, 0.45
    assert_operator luminance(colors["surface"]), :>, 0.75
    assert_operator luminance(colors["close"]), :<, 0.45
    resize_to(1280, 800)
    save_modal_shot("modal-desktop")
    resize_to(390, 844)
    save_modal_shot("modal-mobile")
    resize_to(1280, 800)

    click_on "Done"

    assert_no_selector "[role='dialog']", visible: true
    assert_field "Email address", with: ""

    fill_in "Email address", with: email
    click_on "Get early access"

    assert_selector "[role='dialog']", visible: true, count: 1
    assert_equal 1, page.evaluate_script("document.querySelectorAll('#recording_studio_early_access_success').length")
    click_on "Done"
    assert_no_selector "[role='dialog']", visible: true
    assert RecordingStudioEarlyAccess::Registration.exists?(email: email)
  end

  test "an invalid email shows the field error and leaves the dialog closed" do
    visit recording_studio_early_access.landing_path
    fill_in "Email address", with: "not-an-email"
    click_on "Get early access"

    assert_text "Enter a valid email address."
    assert_no_selector "[role='dialog']", visible: true
    assert_field "Email address", with: "not-an-email"
  end

  test "the embedded form opens the same dialog" do
    email = "plain-#{SecureRandom.hex(4)}@example.com"

    visit bare_signup_path
    fill_in "Email address", with: email
    click_on "Get early access"

    assert_selector "[role='dialog']", visible: true
    within "[role='dialog']" do
      assert_text "You're on the list"
    end
    resize_to(1280, 800)
    save_modal_shot("modal-plain")

    click_on "Done"

    assert_no_selector "[role='dialog']", visible: true
    assert_field "Email address", with: ""
  end

  private

  def resize_to(width, height)
    page.driver.browser.manage.window.resize_to(width, height + 160)
    page.driver.browser.execute_cdp(
      "Emulation.setDeviceMetricsOverride",
      width: width,
      height: height,
      deviceScaleFactor: 1,
      mobile: width < 500
    )
    assert_selector "[role='dialog']", visible: true
  end

  def save_modal_shot(name)
    return unless File.directory?("/opt/cursor")

    directory = "/opt/cursor/artifacts"
    FileUtils.mkdir_p(directory)
    width, height = page.evaluate_script("[window.innerWidth, window.innerHeight]")
    shot = page.driver.browser.execute_cdp(
      "Page.captureScreenshot",
      format: "png",
      fromSurface: true,
      clip: { "x" => 0, "y" => 0, "width" => width, "height" => height, "scale" => 1 }
    )
    File.binwrite(File.join(directory, "#{name}.png"), Base64.decode64(shot["data"]))
  end

  def dialog_colors
    page.evaluate_script(<<~JS)
      (() => {
        const modal = document.getElementById("recording_studio_early_access_success")
        const dialog = document.querySelector("[role='dialog']")
        const title = dialog.querySelector("h3")
        const closeButton = dialog.querySelector("button")
        return {
          title: getComputedStyle(title).color,
          surface: getComputedStyle(dialog).backgroundColor,
          close: getComputedStyle(closeButton).color,
          inBackdrop: Boolean(dialog.closest(".fp-on-backdrop")),
          onBody: modal.parentElement === document.body
        }
      })()
    JS
  end

  def luminance(color)
    channels = color.to_s.scan(/\d+/).first(3).map(&:to_f)
    channels.sum / (channels.length * 255.0)
  end
end
