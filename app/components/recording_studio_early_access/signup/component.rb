# frozen_string_literal: true

module RecordingStudioEarlyAccess
  module Signup
    class Component < ViewComponent::Base
      FRAME_ID = "recording_studio_early_access_signup"
      MODAL_ID = "recording_studio_early_access_success"
      SUCCESS_CONTROLLER = "recording-studio-early-access--success"
      COPY_LIMIT = 200
      DEFAULT_HEADING = "Get early access"
      DEFAULT_DESCRIPTION = "Be among the first to get access when we launch."
      DEFAULT_BUTTON = "Get early access"
      DEFAULT_SUCCESS_TITLE = "You're on the list"
      DEFAULT_SUCCESS = "We'll send you updates and let you know when early access becomes available."
      CARD_DISABLED = [false, "false", "0", 0].freeze

      attr_reader :heading, :description, :button_text, :success_title, :success_message, :result

      # Hosts set each option by name, including the card and the registration result.
      # rubocop:disable-next Metrics/ParameterLists
      def initialize(heading: DEFAULT_HEADING, description: DEFAULT_DESCRIPTION, button_text: DEFAULT_BUTTON,
                     success_title: DEFAULT_SUCCESS_TITLE, success_message: DEFAULT_SUCCESS, card: true, result: nil)
        super()
        @heading = heading
        @description = description
        @button_text = button_text
        @success_title = success_title
        @success_message = success_message
        @card = card
        @result = result
      end

      def self.presented(params)
        {
          heading: copy(params, :heading, DEFAULT_HEADING, allow_blank: true),
          description: copy(params, :description, DEFAULT_DESCRIPTION, allow_blank: true),
          button_text: copy(params, :button_text, DEFAULT_BUTTON),
          success_title: copy(params, :success_title, DEFAULT_SUCCESS_TITLE),
          success_message: copy(params, :success_message, DEFAULT_SUCCESS),
          card: card_enabled?(card_param(params))
        }
      end

      def self.copy(params, key, default, allow_blank: false)
        return default unless params.key?(key) || params.key?(key.to_s)

        raw = params[key]
        raw = params[key.to_s] if raw.nil?
        plain = ActionController::Base.helpers.strip_tags(raw.to_s)
        value = CGI.unescapeHTML(plain).squish.truncate(COPY_LIMIT)
        return if allow_blank && value.blank?

        value.presence || default
      end
      private_class_method :copy

      def self.card_param(params)
        return true unless params.key?(:card) || params.key?("card")

        raw = params[:card]
        raw = params["card"] if raw.nil?
        raw
      end
      private_class_method :card_param

      def self.card_enabled?(raw)
        return true if raw.nil?

        normalized = raw.is_a?(String) ? raw.strip.downcase : raw
        !CARD_DISABLED.include?(normalized)
      end

      def render?
        RecordingStudioEarlyAccess.enabled?
      end

      def success?
        result&.accepted?
      end

      def error_message
        return unless result&.status == :invalid

        result.error
      end

      def submitted_email
        return unless result&.status == :invalid

        result.registration&.email
      end

      def show_heading?
        heading.present?
      end

      def show_description?
        description.present?
      end

      def card?
        self.class.card_enabled?(@card)
      end

      def frame_id
        FRAME_ID
      end

      def modal_id
        MODAL_ID
      end

      def success_modal_data
        {
          controller: SUCCESS_CONTROLLER,
          "#{SUCCESS_CONTROLLER}-flat-pack--modal-outlet": "##{MODAL_ID}"
        }
      end

      def form_path
        if helpers.respond_to?(:recording_studio_early_access)
          helpers.recording_studio_early_access.registrations_path
        elsif helpers.respond_to?(:registrations_path)
          helpers.registrations_path
        else
          RecordingStudioEarlyAccess.registrations_path
        end
      end
    end
  end
end
