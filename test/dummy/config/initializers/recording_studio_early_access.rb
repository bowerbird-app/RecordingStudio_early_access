# frozen_string_literal: true

RecordingStudioEarlyAccess.configure do |config|
  config.enabled = true
  config.landing_title = "Get early access"
  config.landing_subtitle = "Be among the first to get access when we launch."
  config.landing_background_image = "early_access/hero.jpg"
  config.landing_site_logo = "early_access/mark.svg"
  config.landing_site_name = "Bowerbird"
  config.landing_button_text = "Get early access"
  config.landing_privacy_url = -> { main_app.privacy_path }
  config.landing_terms_url = -> { main_app.terms_path }
end
