# frozen_string_literal: true

module RecordingStudioEarlyAccess
  class Configuration
    LANDING_DEFAULTS = {
      landing_title: "Get early access",
      landing_subtitle: "Be among the first to get access when we launch.",
      landing_background_image: -> { asset_path("recording_studio_early_access/hero.jpg") },
      landing_button_text: "Get early access",
      landing_success_title: "You're on the list",
      landing_success_message: "We'll send you updates and let you know when early access becomes available.",
      landing_privacy_url: nil,
      landing_privacy_label: "Privacy Statement",
      landing_terms_url: nil,
      landing_terms_label: "Terms & Conditions",
      landing_footer_links: [],
      landing_seo_title: nil,
      landing_seo_description: nil,
      landing_video_url: nil,
      landing_mobile_video_url: nil,
      landing_video_button_text: "Watch video"
    }.freeze

    attr_accessor :enabled, *LANDING_DEFAULTS.keys
    attr_reader :hooks

    def initialize
      @enabled = true
      @hooks = RecordingStudio::Hooks.new
      LANDING_DEFAULTS.each { |name, value| public_send(:"#{name}=", value) }
    end

    # A String is returned as stored. A Proc runs in the view, so it can call route helpers.
    def resolve(name, view)
      value = public_send(name)
      return value unless value.respond_to?(:call)

      view.instance_exec(&value)
    end

    def to_h
      {
        enabled: enabled,
        hooks_registered: hooks.instance_variable_get(:@registry).transform_values(&:size)
      }.merge(LANDING_DEFAULTS.keys.index_with { |name| public_send(name) })
    end

    def landing_video_title=(_title)
      RecordingStudioEarlyAccess.deprecate_video_title!
    end

    def merge!(hash)
      return unless hash.respond_to?(:each)

      hash.each do |key, value|
        setter = "#{key}="
        public_send(setter, value) if respond_to?(setter)
      end
    end
  end
end
