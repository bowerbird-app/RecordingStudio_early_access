# frozen_string_literal: true

require "application_system_test_case"
require "base64"

class LandingVideoTest < ApplicationSystemTestCase
  YOUTUBE = "https://www.youtube.com/watch?v=dQw4w9WgXcQ"
  PORTRAIT = "/media/portrait.mp4"
  MODAL = RecordingStudioEarlyAccess::Landing::Component::VIDEO_MODAL_ID

  setup do
    @configuration = RecordingStudioEarlyAccess.configuration
    @previous_url = @configuration.landing_video_url
    @previous_mobile = @configuration.landing_mobile_video_url
    @previous_button = @configuration.landing_video_button_text
    @configuration.landing_video_url = YOUTUBE
    @configuration.landing_mobile_video_url = nil
    @configuration.landing_video_button_text = "Watch video"
  end

  teardown do
    @configuration.landing_video_url = @previous_url
    @configuration.landing_mobile_video_url = @previous_mobile
    @configuration.landing_video_button_text = @previous_button
  end

  test "the play button opens the video and closing the dialog removes the player" do
    visit recording_studio_early_access.landing_path
    assert_hero_painted
    assert_equal 0, mounted_frames
    assert page.evaluate_script("document.querySelector('##{MODAL} template')?.content.querySelector('iframe')?.src || ''").include?("youtube-nocookie.com")
    assert_button "Watch video"

    set_viewport(1280, 800)
    assert_column_flush
    assert_button_above_headline
    save_shot("landing-video-desktop")
    assert_button_readable

    set_viewport(390, 844)
    assert_column_flush
    assert_button_above_headline
    save_shot("landing-video-mobile")

    set_viewport(1280, 800)
    click_on "Watch video"

    assert_selector "##{MODAL} [role='dialog']", visible: true
    assert_dialog_named "Watch video"
    assert_equal 1, mounted_frames
    assert_includes mounted_src, "youtube-nocookie.com/embed/dQw4w9WgXcQ"
    assert_modal_settled
    assert_modal_fits

    save_shot("landing-video-modal-desktop")
    set_viewport(390, 844)
    assert_modal_fits
    save_shot("landing-video-modal-mobile")

    close_dialog_with_keyboard

    assert_equal 0, mounted_frames
    assert_no_selector "##{MODAL}", visible: true

    click_on "Watch video"
    assert_equal 1, mounted_frames
    find("##{MODAL} [role='dialog']").send_keys(:escape)
    assert_equal 0, mounted_frames
  end

  test "a direct video file mounts and stops when the dialog closes" do
    @configuration.landing_video_url = "/media/intro.mp4"

    visit recording_studio_early_access.landing_path
    assert_equal 0, page.evaluate_script("document.querySelectorAll('video').length")

    click_on "Watch video"
    playing = page.evaluate_script(<<~JS)
      (() => {
        const video = document.querySelector("##{MODAL} video")
        if (!video) return null
        return { src: video.getAttribute("src"), controls: video.controls, paused: video.paused }
      })()
    JS
    assert_equal "/media/intro.mp4", playing["src"]
    assert playing["controls"]
    assert playing["paused"]

    find("##{MODAL} [aria-label='Close']").click
    assert_equal 0, page.evaluate_script("document.querySelectorAll('video').length")
  end

  test "without a video url the landing page has no play button" do
    @configuration.landing_video_url = nil
    @configuration.landing_mobile_video_url = nil

    visit recording_studio_early_access.landing_path

    assert_no_button "Watch video"
    assert_no_selector "##{MODAL}", visible: :all
  end

  test "a phone mounts the portrait player and a desktop mounts the landscape player" do
    @configuration.landing_mobile_video_url = PORTRAIT

    visit recording_studio_early_access.landing_path
    assert_equal 2, page.evaluate_script("document.querySelectorAll('##{MODAL} template').length")
    assert_equal 0, mounted_players

    set_viewport(1280, 800)
    click_on "Watch video"
    assert_selector "##{MODAL} [role='dialog']", visible: true
    assert_modal_settled
    shape = player_box
    assert_equal 1, shape["iframes"]
    assert_equal 0, shape["videos"]
    assert_landscape_fills(shape)
    assert_player_inside(shape)
    assert_close_chip
    save_shot("desktop-landscape-video-modal")

    find("##{MODAL} [aria-label='Close']").click
    assert_equal 0, mounted_players

    set_viewport(390, 844)
    click_on "Watch video"
    assert_modal_settled
    shape = player_box
    assert_equal 0, shape["iframes"]
    assert_equal 1, shape["videos"]
    assert_equal PORTRAIT, shape["src"]
    assert_portrait_fills(shape)
    assert_player_inside(shape)
    assert_close_chip
    save_shot("mobile-portrait-video-modal")

    page.execute_script("document.dispatchEvent(new Event('turbo:before-cache', { bubbles: true }))")
    assert_equal 0, mounted_players

    click_on "Watch video"
    assert_equal 1, mounted_players
    find("##{MODAL} [role='dialog']").send_keys(:escape)
    assert_equal 0, mounted_players
  end

  test "767px uses the mobile template and 768px uses the desktop template" do
    @configuration.landing_mobile_video_url = PORTRAIT

    visit recording_studio_early_access.landing_path

    set_viewport(767, 900)
    click_on "Watch video"
    assert_equal PORTRAIT, player_box["src"]
    assert_equal 1, mounted_players
    find("##{MODAL} [aria-label='Close']").click
    assert_equal 0, mounted_players

    set_viewport(768, 900)
    click_on "Watch video"
    assert_includes player_box["src"], "youtube-nocookie.com/embed/dQw4w9WgXcQ"
    assert_equal 1, player_box["iframes"]
    assert_equal 0, player_box["videos"]
  end

  test "a single configured video plays on the other screen size" do
    @configuration.landing_video_url = nil
    @configuration.landing_mobile_video_url = PORTRAIT

    visit recording_studio_early_access.landing_path
    set_viewport(1280, 800)
    click_on "Watch video"
    shape = player_box
    assert_equal PORTRAIT, shape["src"]
    assert_operator shape["ratio"], :<, 0.7
    assert_player_inside(shape)
    assert_equal 1, mounted_players

    @configuration.landing_video_url = "/media/intro.mp4"
    @configuration.landing_mobile_video_url = nil
    visit recording_studio_early_access.landing_path
    set_viewport(390, 844)
    click_on "Watch video"
    shape = player_box
    assert_equal "/media/intro.mp4", shape["src"]
    assert_operator shape["ratio"], :>, 1
    assert_equal 1, mounted_players
  end

  private

  def mounted_frames
    page.evaluate_script("document.querySelectorAll('iframe').length")
  end

  def mounted_players
    page.evaluate_script("document.querySelectorAll('iframe, video').length")
  end

  def player_box
    page.evaluate_script(<<~JS)
      (() => {
        const dialog = document.querySelector("##{MODAL} [role='dialog']")
        const player = dialog ? dialog.querySelector("iframe, video") : null
        const playerBox = player ? player.getBoundingClientRect() : { top: 0, bottom: 0, left: 0, right: 0, width: 0, height: 0 }
        const dialogBox = dialog ? dialog.getBoundingClientRect() : { top: 0, bottom: 0, left: 0, right: 0 }
        const style = dialog ? getComputedStyle(dialog) : { paddingTop: "", paddingRight: "", paddingBottom: "", paddingLeft: "", borderLeftWidth: "0", borderRightWidth: "0", borderTopWidth: "0", borderBottomWidth: "0" }
        const body = dialog ? dialog.querySelector(".flat-pack-modal__body") : null
        const bodyStyle = body ? getComputedStyle(body) : null
        const borderLeft = parseFloat(style.borderLeftWidth) || 0
        const borderRight = parseFloat(style.borderRightWidth) || 0
        const borderTop = parseFloat(style.borderTopWidth) || 0
        const borderBottom = parseFloat(style.borderBottomWidth) || 0
        return {
          iframes: document.querySelectorAll("iframe").length,
          videos: document.querySelectorAll("video").length,
          src: player ? (player.getAttribute("src") || player.src || "") : "",
          ratio: playerBox.height > 0 ? playerBox.width / playerBox.height : 0,
          playerTop: playerBox.top,
          playerBottom: playerBox.bottom,
          playerLeft: playerBox.left,
          playerRight: playerBox.right,
          playerHeight: playerBox.height,
          dialogTop: dialogBox.top,
          dialogBottom: dialogBox.bottom,
          dialogLeft: dialogBox.left,
          dialogRight: dialogBox.right,
          height: window.innerHeight,
          width: window.innerWidth,
          paddingTop: style.paddingTop,
          paddingRight: style.paddingRight,
          paddingBottom: style.paddingBottom,
          paddingLeft: style.paddingLeft,
          bodyPaddingTop: bodyStyle ? bodyStyle.paddingTop : "",
          bodyPaddingRight: bodyStyle ? bodyStyle.paddingRight : "",
          bodyPaddingBottom: bodyStyle ? bodyStyle.paddingBottom : "",
          bodyPaddingLeft: bodyStyle ? bodyStyle.paddingLeft : "",
          insetLeft: playerBox.left - (dialogBox.left + borderLeft),
          insetRight: (dialogBox.right - borderRight) - playerBox.right,
          insetTop: playerBox.top - (dialogBox.top + borderTop),
          insetBottom: (dialogBox.bottom - borderBottom) - playerBox.bottom
        }
      })()
    JS
  end

  def assert_dialog_named(text)
    named = page.evaluate_script(<<~JS)
      (() => {
        const dialog = document.querySelector("##{MODAL} [role='dialog']")
        const id = dialog && dialog.getAttribute("aria-labelledby")
        const label = id && document.getElementById(id)
        if (!label) return { text: "", hidden: false }
        const style = getComputedStyle(label)
        return {
          text: label.textContent.trim(),
          hidden: style.position === "absolute" && parseFloat(style.width) <= 1
        }
      })()
    JS
    assert_equal text, named["text"]
    assert named["hidden"], named.inspect
  end

  def assert_dialog_padding_none(box)
    %w[paddingTop paddingRight paddingBottom paddingLeft bodyPaddingTop bodyPaddingRight bodyPaddingBottom bodyPaddingLeft].each do |key|
      assert_equal "0px", box[key], "#{key} #{box.inspect}"
    end
  end

  def assert_landscape_fills(box)
    assert_dialog_padding_none(box)
    assert_operator box["ratio"], :>, 1.7
    assert_operator box["ratio"], :<, 1.85
    assert_in_delta 0, box["insetLeft"], 2, box.inspect
    assert_in_delta 0, box["insetRight"], 2, box.inspect
    assert_in_delta 0, box["insetTop"], 2, box.inspect
    assert_in_delta 0, box["insetBottom"], 2, box.inspect
  end

  def assert_portrait_fills(box)
    assert_dialog_padding_none(box)
    assert_operator box["ratio"], :>, 0.5
    assert_operator box["ratio"], :<, 0.65
    assert_in_delta 0, box["insetTop"], 2, box.inspect
    assert_in_delta 0, box["insetBottom"], 2, box.inspect
    assert_in_delta box["insetLeft"], box["insetRight"], 2, box.inspect
  end

  def assert_close_chip
    chip = page.evaluate_script(<<~JS)
      (() => {
        const dialog = document.querySelector("##{MODAL} [role='dialog']")
        const button = dialog.querySelector("button[aria-label='Close']")
        const style = getComputedStyle(button)
        const box = button.getBoundingClientRect()
        const dialogBox = dialog.getBoundingClientRect()
        return {
          background: style.backgroundColor,
          width: box.width,
          height: box.height,
          inside: box.top >= dialogBox.top - 1 && box.bottom <= dialogBox.bottom + 1 && box.left >= dialogBox.left - 1 && box.right <= dialogBox.right + 1
        }
      })()
    JS
    assert_operator chip["width"], :>, 20, chip.inspect
    assert_operator chip["height"], :>, 20, chip.inspect
    assert chip["inside"], chip.inspect
    refute_match(/(?:,|\/)\s*0(?:\.0+)?\s*\)\z/, chip["background"].to_s)
  end

  def close_dialog_with_keyboard
    assert_selector "##{MODAL} button[aria-label='Close']:focus"
    page.driver.browser.switch_to.active_element.send_keys(:enter)
  end

  def assert_player_inside(box)
    assert_operator box["playerHeight"], :>, 120, box.inspect
    assert_operator box["playerTop"], :>=, -1
    assert_operator box["playerLeft"], :>=, -1
    assert_operator box["playerBottom"], :<=, box["height"] + 1
    assert_operator box["playerRight"], :<=, box["width"] + 1
    assert_operator box["dialogTop"], :>=, -1
    assert_operator box["dialogLeft"], :>=, -1
    assert_operator box["dialogBottom"], :<=, box["height"] + 1
    assert_operator box["dialogRight"], :<=, box["width"] + 1
    assert_operator box["playerTop"], :>=, box["dialogTop"] - 1
    assert_operator box["playerBottom"], :<=, box["dialogBottom"] + 1
  end

  def mounted_src
    page.evaluate_script("document.querySelector('iframe')?.src || ''")
  end

  def assert_hero_painted
    loaded = page.document.synchronize do
      state = page.evaluate_script(<<~JS)
        (() => {
          const img = document.querySelector("[data-flat-pack-layout-background] img")
          if (!img) return { complete: false, width: 0 }
          return { complete: img.complete, width: img.naturalWidth }
        })()
      JS
      raise Capybara::ExpectationNotMet, "hero not painted" unless state["complete"] && state["width"].to_i.positive?

      state
    end
    assert_operator loaded["width"], :>, 0
  end

  def assert_button_above_headline
    gap = page.evaluate_script(<<~JS)
      (() => {
        const button = [...document.querySelectorAll("button")].find((node) => node.textContent.includes("Watch video"))
        const title = document.querySelector("h1")
        const buttonBox = button.getBoundingClientRect()
        const titleBox = title.getBoundingClientRect()
        return { above: buttonBox.bottom <= titleBox.top, space: titleBox.top - buttonBox.bottom }
      })()
    JS
    assert gap["above"]
    assert_operator gap["space"], :>=, 12
    assert_operator gap["space"], :<=, 32
  end

  def assert_button_readable
    colors = page.evaluate_script(<<~JS)
      (() => {
        const button = [...document.querySelectorAll("button")].find((node) => node.textContent.includes("Watch video"))
        const style = getComputedStyle(button)
        const icon = button.querySelector("svg")
        const fill = style.backgroundColor
        return {
          style: button.getAttribute("data-fp-style"),
          text: style.color,
          fill: fill,
          transparent: fill === "transparent" || /,\\s*0\\s*\\)$/.test(fill) || /\\/\\s*0(?:\\.0+)?\\s*\\)/.test(fill),
          icon: icon ? getComputedStyle(icon).color : "",
          title: getComputedStyle(document.querySelector("h1")).color
        }
      })()
    JS
    assert_equal "ghost", colors["style"]
    assert colors["transparent"], colors["fill"]
    assert_operator luminance(colors["text"]), :>, 0.85, colors["text"]
    assert_in_delta luminance(colors["text"]), luminance(colors["title"]), 0.05
    assert_in_delta luminance(colors["icon"]), luminance(colors["text"]), 0.05
  end

  def assert_modal_settled
    page.document.synchronize do
      opacity = page.evaluate_script(<<~JS)
        getComputedStyle(document.querySelector("##{MODAL} [role='dialog']")).opacity
      JS
      raise Capybara::ExpectationNotMet, "dialog still entering" unless opacity.to_f >= 0.99
    end
  end

  def assert_modal_fits
    box = page.evaluate_script(<<~JS)
      (() => {
        const dialog = document.querySelector("##{MODAL} [role='dialog']")
        const rect = dialog.getBoundingClientRect()
        return { bottom: rect.bottom, right: rect.right, top: rect.top, left: rect.left, height: window.innerHeight, width: window.innerWidth }
      })()
    JS
    assert_operator box["top"], :>=, -1
    assert_operator box["left"], :>=, -1
    assert_operator box["bottom"], :<=, box["height"] + 1
    assert_operator box["right"], :<=, box["width"] + 1
  end

  def assert_column_flush
    placement = page.evaluate_script(<<~JS)
      (() => {
        const wrapper = document.querySelector(".fp-layout-column > .flex-col")
        const nav = document.querySelector(".fp-layout-top-nav")
        const box = wrapper.getBoundingClientRect()
        const anchor = nav ? nav.getBoundingClientRect().bottom : 0
        const doc = document.documentElement
        return {
          gap: Math.abs(box.top - anchor),
          scrollGap: doc.scrollHeight - doc.clientHeight,
          wrapperBottom: box.bottom,
          innerHeight: window.innerHeight
        }
      })()
    JS
    assert_operator placement["gap"], :<, 2
    assert_operator placement["scrollGap"], :<=, 1
    assert_operator placement["wrapperBottom"], :<=, placement["innerHeight"] + 1
  end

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

  def save_shot(name)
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

  def luminance(color)
    text = color.to_s
    if (match = text.match(/oklch\(\s*([\d.]+)(%?)/))
      value = match[1].to_f
      return match[2] == "%" ? value / 100.0 : value
    end

    channels = text.scan(/[\d.]+/).first(3).map(&:to_f)
    return 0 if channels.empty?

    scale = channels.max > 1 ? 255.0 : 1.0
    channels.sum / (channels.length * scale)
  end
end
