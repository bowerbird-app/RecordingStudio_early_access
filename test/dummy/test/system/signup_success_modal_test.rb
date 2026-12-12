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

  test "the landing brand sits in the top left and stays clear of the title" do
    visit recording_studio_early_access.landing_path
    assert_text "Bowerbird"
    assert_selector "[data-early-access-brand] img"

    set_viewport(1280, 800)
    save_modal_shot("landing-brand-desktop")
    assert_brand_clear_of_title

    set_viewport(390, 844)
    save_modal_shot("landing-brand-mobile")
    assert_brand_clear_of_title
  end

  test "the landing column sits flush and stays inside the viewport" do
    visit recording_studio_early_access.landing_path
    set_viewport(1280, 800)
    save_modal_shot("landing-centered-desktop")
    assert_column_flush

    page.execute_script(<<~JS)
      document.documentElement.style.setProperty("--top-nav-height", "72px")
      document.documentElement.style.setProperty("--page-layout-padding-block", "24px")
    JS
    assert_column_flush(nav_height: "72px", padding: "24px")

    set_viewport(390, 844)
    save_modal_shot("landing-centered-mobile")
    assert_column_flush(nav_height: "72px", padding: "24px")
  end

  test "the landing email field matches the button height" do
    visit recording_studio_early_access.landing_path
    set_viewport(1280, 800)
    heights = field_heights
    save_modal_shot("landing-desktop")
    assert_in_delta heights["input"], heights["button"], 1,
                    "email #{heights["input"]}px, button #{heights["button"]}px"
    write_heights(heights)

    set_viewport(390, 844)
    save_modal_shot("landing-mobile")
    mobile = field_heights
    assert_in_delta mobile["input"], mobile["button"], 1
  end

  private

  def set_viewport(width, height)
    page.driver.browser.manage.window.resize_to(width, height + 160)
    page.driver.browser.execute_cdp(
      "Emulation.setDeviceMetricsOverride",
      width: width,
      height: height,
      deviceScaleFactor: 1,
      mobile: width < 500
    )
  end

  def resize_to(width, height)
    set_viewport(width, height)
    assert_selector "[role='dialog']", visible: true
  end

  def assert_column_flush(nav_height: nil, padding: nil)
    placement = page.evaluate_script(<<~JS)
      (() => {
        const wrapper = document.querySelector(".fp-layout-column > .relative")
        const nav = document.querySelector(".fp-layout-top-nav")
        const box = wrapper.getBoundingClientRect()
        const anchor = nav ? nav.getBoundingClientRect().bottom : 0
        const root = getComputedStyle(document.documentElement)
        const doc = document.documentElement
        return {
          gap: Math.abs(box.top - anchor),
          scrollGap: doc.scrollHeight - doc.clientHeight,
          wrapperBottom: box.bottom,
          innerHeight: window.innerHeight,
          marginTop: getComputedStyle(wrapper).marginTop,
          marginBottom: getComputedStyle(wrapper).marginBottom,
          navHeight: root.getPropertyValue("--top-nav-height").trim(),
          padding: root.getPropertyValue("--page-layout-padding-block").trim()
        }
      })()
    JS

    assert_operator placement["gap"], :<, 2
    assert_operator placement["scrollGap"], :<=, 1
    assert_operator placement["wrapperBottom"], :<=, placement["innerHeight"] + 1
    assert_equal placement["marginTop"], placement["marginBottom"]
    refute_equal "0px", placement["navHeight"]
    refute_equal "0px", placement["padding"]
    assert_equal nav_height, placement["navHeight"] if nav_height
    assert_equal padding, placement["padding"] if padding
  end

  def assert_brand_clear_of_title
    placement = page.evaluate_script(<<~JS)
      (() => {
        const brand = document.querySelector("[data-early-access-brand]").getBoundingClientRect()
        const title = document.querySelector(".fp-hero-title").getBoundingClientRect()
        const overlaps = !(
          brand.right < title.left ||
          brand.left > title.right ||
          brand.bottom < title.top ||
          brand.top > title.bottom
        )
        const titleCenter = (title.left + title.right) / 2
        return {
          overlaps: overlaps,
          brandTop: brand.top,
          brandLeft: brand.left,
          titleOffset: Math.abs(titleCenter - (window.innerWidth / 2))
        }
      })()
    JS

    refute placement["overlaps"]
    assert_operator placement["brandTop"], :<, 96
    assert_operator placement["brandLeft"], :<, 96
    assert_operator placement["titleOffset"], :<, 24
  end

  def field_heights
    page.evaluate_script(<<~JS)
      (() => {
        const input = document.querySelector("input[type='email']")
        const button = document.querySelector("button[type='submit']")
        return {
          input: input.getBoundingClientRect().height,
          button: button.getBoundingClientRect().height
        }
      })()
    JS
  end

  def write_heights(heights)
    return unless File.directory?("/opt/cursor")

    File.write(
      "/opt/cursor/artifacts/landing-heights.json",
      JSON.generate(input: heights["input"], button: heights["button"])
    )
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
