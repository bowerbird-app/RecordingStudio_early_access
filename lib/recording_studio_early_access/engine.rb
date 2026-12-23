# frozen_string_literal: true

require "recording_studio_early_access/frontend"

module RecordingStudioEarlyAccess
  class Engine < ::Rails::Engine
    isolate_namespace RecordingStudioEarlyAccess

    initializer "recording_studio_early_access.deprecator" do |app|
      app.deprecators[:recording_studio_early_access] = RecordingStudioEarlyAccess.deprecator
    end

    class << self
      def apply_model_extensions(target)
        apply_extensions(target, extensions_for(:model, extension_keys_for(target)))
      end

      def apply_controller_extensions(target)
        apply_extensions(target, extensions_for(:controller, extension_keys_for(target)))
      end

      private

      def extensions_for(kind, names)
        hooks = RecordingStudioEarlyAccess.configuration.hooks
        Array(names).flat_map do |name|
          if kind == :model
            hooks.model_extensions_for(name)
          else
            hooks.controller_extensions_for(name)
          end
        end
      end

      def apply_extensions(target, extensions)
        return unless target

        applied = target.instance_variable_get(:@recording_studio_early_access_applied_extensions) || identity_hash

        extensions.flatten.compact.each do |extension|
          next if applied[extension]

          target.class_eval(&extension)
          applied[extension] = true
        end

        target.instance_variable_set(:@recording_studio_early_access_applied_extensions, applied)
      end

      def extension_keys_for(target)
        names = [target.name, target.name&.demodulize].compact.uniq
        names.map(&:to_sym)
      end

      def identity_hash
        {}.compare_by_identity
      end
    end

    # Run before_initialize hooks
    initializer "recording_studio_early_access.before_initialize",
                before: "recording_studio_early_access.load_config" do |_app|
      RecordingStudioEarlyAccess.configuration.hooks.run(:before_initialize, self)
    end

    initializer "recording_studio_early_access.load_config" do |app|
      # Load config/recording_studio_early_access.yml via Rails config_for if present
      if app.respond_to?(:config_for)
        begin
          yaml = begin
            app.config_for(:recording_studio_early_access)
          rescue StandardError
            nil
          end
          RecordingStudioEarlyAccess.configuration.merge!(yaml) if yaml.respond_to?(:each)
        rescue StandardError => _e
          # ignore load errors; host app can provide initializer overrides
        end
      end

      # Merge Rails.application.config.x.recording_studio_early_access if present
      if app.config.respond_to?(:x) && app.config.x.respond_to?(:recording_studio_early_access)
        xcfg = app.config.x.recording_studio_early_access
        if xcfg.respond_to?(:to_h)
          RecordingStudioEarlyAccess.configuration.merge!(xcfg.to_h)
        else
          begin
            # try converting OrderedOptions
            hash = {}
            xcfg.each_pair { |k, v| hash[k] = v } if xcfg.respond_to?(:each_pair)
            RecordingStudioEarlyAccess.configuration.merge!(hash) if hash&.any?
          rescue StandardError => _e
            # ignore
          end
        end
      end

      # Run on_configuration hooks after config is loaded
      RecordingStudioEarlyAccess.configuration.hooks.run(:on_configuration, RecordingStudioEarlyAccess.configuration)
    end

    # Run after_initialize hooks
    initializer "recording_studio_early_access.after_initialize",
                after: "recording_studio_early_access.load_config" do |_app|
      RecordingStudioEarlyAccess.configuration.hooks.run(:after_initialize, self)
    end

    # Apply model extensions when models are loaded
    initializer "recording_studio_early_access.apply_model_extensions" do
      config.to_prepare do
        next unless defined?(ActiveRecord::Base)

        ActiveRecord::Base.descendants.each do |model|
          next if model.abstract_class?

          RecordingStudioEarlyAccess::Engine.apply_model_extensions(model)
        end
      end
    end

    # Apply controller extensions
    initializer "recording_studio_early_access.apply_controller_extensions" do
      config.to_prepare do
        next unless defined?(ActionController::Base)

        ActionController::Base.descendants.each do |controller|
          RecordingStudioEarlyAccess::Engine.apply_controller_extensions(controller)
        end
      end
    end

    include Frontend

    initializer "recording_studio_early_access.admin", before: :eager_load! do
      require "recording_studio_admin"
      require "recording_studio_early_access/admin"

      config.to_prepare { RecordingStudioEarlyAccess.register_admin! }
    end

    initializer "recording_studio_early_access.signup_notifications" do
      config.to_prepare { RecordingStudioEarlyAccess::SignupNotifications.register! }
    end
  end
end
