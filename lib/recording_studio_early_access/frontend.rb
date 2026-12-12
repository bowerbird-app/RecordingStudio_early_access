# frozen_string_literal: true

module RecordingStudioEarlyAccess
  module Frontend
    def self.included(base)
      register_assets(base)
      register_importmap(base)
    end

    def self.register_assets(base)
      base.initializer "recording_studio_early_access.assets" do |app|
        next unless app.config.respond_to?(:assets)

        app.config.assets.paths << base.root.join("app/javascript")
      end
    end

    def self.register_importmap(base)
      base.initializer "recording_studio_early_access.importmap", before: "importmap" do |app|
        next unless app.config.respond_to?(:importmap)

        app.config.importmap.paths << base.root.join("config/importmap.rb")
      end
    end
  end
end
