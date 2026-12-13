# frozen_string_literal: true

require "uri"

module RecordingStudioEarlyAccess
  class LandingVideo
    MAX_BYTES = 2048
    EXTENSIONS = %w[.mp4 .webm].freeze

    class Player
      def initialize(embed: nil, url: nil)
        @embed = embed
        @url = url
        freeze
      end

      attr_reader :embed, :url

      def embed?
        !embed.nil?
      end

      def same_source?(other)
        return false unless other.is_a?(Player)
        return url == other.url if url || other.url

        embed == other.embed
      end
    end

    class Frame
      LANDSCAPE = Rational(16, 9)
      PORTRAIT = Rational(9, 16)

      def self.for(player, role, dedicated_file: false)
        ratio = player.embed? ? player.embed.aspect_ratio : file_ratio(dedicated_file)
        new(player, role, ratio)
      end

      def self.file_ratio(dedicated_file)
        dedicated_file ? PORTRAIT : LANDSCAPE
      end
      private_class_method :file_ratio

      def initialize(player, role, ratio)
        @player = player
        @role = role
        @ratio = ratio
        freeze
      end

      attr_reader :player, :role, :ratio

      def embed?
        player.embed?
      end

      def file?
        !embed?
      end

      def portrait?
        ratio < 1
      end

      def shell?
        file? || portrait?
      end

      def shell_class
        return "relative mx-auto w-full aspect-[9/16]" if file? && portrait?
        return "relative w-full aspect-[16/9]" if file?

        "mx-auto w-full"
      end

      def cap_style
        "max-width: calc(75svh * #{ratio.numerator} / #{ratio.denominator})"
      end
    end

    def self.resolve(url)
      text = stripped(url)
      return if text.nil?

      embed = video_embed(text)
      return Player.new(embed: embed) if embed

      direct = direct_url(text)
      Player.new(url: direct) if direct
    rescue StandardError
      nil
    end

    def self.frames(desktop_url, mobile_url)
      desktop = resolve(desktop_url)
      mobile = resolve(mobile_url)
      return [] if desktop.nil? && mobile.nil?
      return distinct_frames(desktop, mobile) if distinct?(desktop, mobile)

      shared_frame(desktop, mobile)
    end

    def self.distinct?(desktop, mobile)
      desktop && mobile && !desktop.same_source?(mobile)
    end
    private_class_method :distinct?

    def self.distinct_frames(desktop, mobile)
      [
        Frame.for(desktop, :desktop),
        Frame.for(mobile, :mobile, dedicated_file: !mobile.embed?)
      ]
    end
    private_class_method :distinct_frames

    def self.shared_frame(desktop, mobile)
      player = desktop || mobile
      role = desktop ? :desktop : :mobile
      [Frame.for(player, role, dedicated_file: desktop.nil? && !player.embed?)]
    end
    private_class_method :shared_frame

    def self.stripped(url)
      return unless url.is_a?(String)

      text = url.strip
      text unless text.empty?
    end
    private_class_method :stripped

    def self.video_embed(text)
      embed = RecordingStudio::ExternalEmbed.resolve(text)
      return unless embed.respond_to?(:supported?) && embed.supported?
      return unless embed.content_type == :video

      embed
    end
    private_class_method :video_embed

    def self.direct_url(text)
      return if blocked?(text)
      return relative_url(text) if site_path?(text)
      return unless http_url?(text)

      uri = URI.parse(text)
      text if uri.host.present? && video_path?(uri.path)
    end
    private_class_method :direct_url

    def self.blocked?(text)
      text.bytesize > MAX_BYTES || text.match?(/[[:cntrl:]]/) || text.match?(/[[:space:]]/) || text.include?("\\")
    end
    private_class_method :blocked?

    def self.site_path?(text)
      text.start_with?("/") && !text.start_with?("//")
    end
    private_class_method :site_path?

    def self.http_url?(text)
      uri = URI.parse(text)
      return false unless uri.is_a?(URI::HTTP)
      return false unless %w[http https].include?(uri.scheme)
      return false if uri.userinfo
      return false if text.match?(%r{\Ahttps?://[^/?#]*:\d+}i)

      true
    rescue URI::InvalidURIError
      false
    end
    private_class_method :http_url?

    def self.relative_url(text)
      path = text.split(/[?#]/, 2).first
      return if path.split("/").include?("..")
      return unless video_path?(path)

      text
    end
    private_class_method :relative_url

    def self.video_path?(path)
      EXTENSIONS.include?(File.extname(path.to_s).downcase)
    end
    private_class_method :video_path?
  end
end
