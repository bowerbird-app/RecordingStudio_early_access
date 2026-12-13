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
