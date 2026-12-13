# frozen_string_literal: true

RecordingStudioEarlyAccess.configure do |config|
  # config.enabled = true
  # config.landing_title = "Get early access"
  # config.landing_subtitle = "Be among the first to get access when we launch."
  # The bundled hero is the default. A string or a proc replaces it. nil removes it.
  # config.landing_background_image = "brand/sky.jpg"
  # config.landing_background_image = nil
  # config.landing_button_text = "Get early access"
  # config.landing_success_title = "You're on the list"
  # config.landing_success_message = "We'll send you updates and let you know when early access becomes available."
  # config.landing_privacy_label = "Privacy Statement"
  # config.landing_terms_label = "Terms & Conditions"
  # A Proc runs in the view. Host routes from the engine view use main_app.
  # config.landing_privacy_url = -> { main_app.privacy_path }
  # config.landing_terms_url = -> { main_app.terms_path }
  # Leave the video URL unset and the page has no play button.
  # A YouTube or Vimeo URL uses recording_studio_external_embed.
  # An http, https, or site path ending in .mp4 or .webm uses the browser player.
  # config.landing_video_url = "https://www.youtube.com/watch?v=VIDEO_ID"
  # config.landing_mobile_video_url = "https://www.youtube.com/shorts/VIDEO_ID"
  # Leave the mobile URL unset and the desktop video plays on every screen.
  # A direct .mp4 or .webm on the mobile URL uses a 9:16 frame.
  # config.landing_video_button_text = "Watch video"
  # config.landing_video_title = "A short walkthrough"
end
