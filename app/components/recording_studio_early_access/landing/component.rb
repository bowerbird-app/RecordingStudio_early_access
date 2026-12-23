# frozen_string_literal: true

module RecordingStudioEarlyAccess
  module Landing
    class Component < ViewComponent::Base
      VIDEO_MODAL_ID = "recording_studio_early_access_video"
      VIDEO_CONTROLLER = "recording-studio-early-access--landing-video"

      def initialize(**overrides)
        super()
        @overrides = overrides.symbolize_keys
        RecordingStudioEarlyAccess.deprecate_video_title! if @overrides.key?(:video_title)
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

      def button_text
        read(:button_text).presence
      end

      def success_title
        read(:success_title).presence
      end

      def success_message
        read(:success_message).presence
      end

      def video_frames
        return @video_frames if defined?(@video_frames)

        @video_frames = LandingVideo.frames(read(:video_url), read(:mobile_video_url))
      end

      def player?
        video_frames.any?
      end

      def player
        video_frames.first&.player
      end

      def video_button_text
        read(:video_button_text).to_s.strip.presence || "Watch video"
      end

      def play_button
        FlatPack::Button::Component.new(
          text: video_button_text,
          style: :ghost,
          type: "button",
          round: true,
          icon: "play",
          data: { modal_id: VIDEO_MODAL_ID }
        )
      end

      def video_modal_options
        {
          id: VIDEO_MODAL_ID,
          size: :xl,
          padding: :none,
          title: video_button_text,
          data: video_modal_data
        }
      end

      def video_modal_data
        opened = "flat-pack:modal-opened->#{VIDEO_CONTROLLER}#mount"
        closed = "flat-pack:modal-closed->#{VIDEO_CONTROLLER}#teardown"
        cache = "turbo:before-cache@document->#{VIDEO_CONTROLLER}#teardown"
        { controller: VIDEO_CONTROLLER, action: "#{opened} #{closed} #{cache}" }
      end

      def legal_links
        [legal_link(:privacy_url, :privacy_label), legal_link(:terms_url, :terms_label)].compact
      end

      def footer_links
        Array(read(:footer_links)).filter_map do |entry|
          next unless entry.respond_to?(:[])

          url = resolved_link_text(entry[:url] || entry["url"])
          label = resolved_link_text(entry[:label] || entry["label"])
          { url: url, label: label } if url.present? && label.present?
        end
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
        view ||= helpers
        if @overrides.key?(name)
          value = @overrides[name]
          return value unless value.respond_to?(:call)

          return view.instance_exec(&value)
        end

        RecordingStudioEarlyAccess.configuration.resolve(:"landing_#{name}", view)
      end

      def legal_link(url_name, label_name)
        url = read(url_name).to_s.strip
        label = read(label_name).to_s.strip
        return if url.blank? || label.blank?

        { url: url, label: label }
      end

      def resolved_link_text(value)
        (value.respond_to?(:call) ? helpers.instance_exec(&value) : value).to_s.strip
      end
    end
  end
end
