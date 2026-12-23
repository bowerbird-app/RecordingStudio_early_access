# frozen_string_literal: true

RecordingStudioEarlyAccess.configure do |config|
  config.enabled = true
  config.landing_title = "Get early access"
  config.landing_subtitle = "Be among the first to get access when we launch."
  config.landing_button_text = "Get early access"
  config.landing_privacy_url = -> { main_app.privacy_path }
  config.landing_terms_url = -> { main_app.terms_path }
  config.landing_footer_links = [
    { label: "Help", url: -> { main_app.help_path } },
    { label: "Press Center", url: -> { main_app.press_path } }
  ]
  # config.landing_video_url = "https://www.youtube.com/watch?v=VIDEO_ID"
  # config.landing_mobile_video_url = "https://www.youtube.com/shorts/VIDEO_ID"
end
