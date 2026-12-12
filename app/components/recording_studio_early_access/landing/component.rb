# frozen_string_literal: true

module RecordingStudioEarlyAccess
  module Landing
    class Component < ViewComponent::Base
      renders_one :brand

      def initialize(**overrides)
        super()
        @overrides = overrides.symbolize_keys
      end

      def title
        read(:title).to_s
      end

      def subtitle
        read(:subtitle).to_s
      end

      def background_image(view = nil)
        read(:background_image, view).to_s.strip.presence
      end

      def site_logo
        read(:site_logo).to_s.strip.presence
      end

      def site_name
        read(:site_name).to_s.strip.presence
      end

      def show_brand?
        brand? || site_logo.present? || site_name.present?
      end

      def button_text
        read(:button_text).presence
      end

      def success_title
        read(:success_title).presence
      end

      def success_message
        read(:success_message).presence
      end

      def legal_links
        [
          legal_link(:privacy_url, :privacy_label),
          legal_link(:terms_url, :terms_label)
        ].compact
      end

      def signup_component
        options = { heading: nil, description: nil, card: false }
        options[:button_text] = button_text if button_text.present?
        options[:success_title] = success_title if success_title.present?
        options[:success_message] = success_message if success_message.present?
        Signup::Component.new(**options)
      end

      private

      def read(name, view = nil)
        return @overrides[name] if @overrides.key?(name)

        RecordingStudioEarlyAccess.configuration.resolve(:"landing_#{name}", view || helpers)
      end

      def legal_link(url_name, label_name)
        url = read(url_name).to_s.strip
        label = read(label_name).to_s.strip
        return if url.blank? || label.blank?

        { url: url, label: label }
      end
    end
  end
end
