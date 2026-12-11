# frozen_string_literal: true

require "rails/generators"

module RecordingStudioEarlyAccess
  module Generators
    class InstallGenerator < Rails::Generators::Base
      source_root File.expand_path("templates", __dir__)

      desc "Installs RecordingStudioEarlyAccess engine into your application"

      class_option(
        :mount_path,
        type: :string,
        default: "/recording_studio_early_access",
        desc: "Route prefix used when mounting the engine"
      )

      def mount_engine
        route %(mount RecordingStudioEarlyAccess::Engine, at: "#{options[:mount_path]}")
      end

      def copy_initializer
        template "recording_studio_early_access_initializer.rb", "config/initializers/recording_studio_early_access.rb"
      end

      def add_yaml_config
        prompt = "Add `config/recording_studio_early_access.yml` for environment-specific settings? [y/N]"
        return unless yes?(prompt)

        template "recording_studio_early_access.yml", "config/recording_studio_early_access.yml"
      end

      def add_tailwind_source
        tailwind_css_path = Rails.root.join("app/assets/tailwind/application.css")
        return show_missing_tailwind_notice unless File.exist?(tailwind_css_path)

        tailwind_content = File.read(tailwind_css_path)
        missing_lines = missing_tailwind_source_lines(tailwind_content)

        if missing_lines.empty?
          say "Tailwind already configured to include RecordingStudioEarlyAccess sources.", :green
          say_flatpack_install_note
          return
        end

        if tailwind_content.include?('@import "tailwindcss"')
          inject_tailwind_sources(tailwind_css_path, missing_lines)
          return
        end

        show_manual_tailwind_notice(missing_lines)
      end

      def show_readme
        readme "INSTALL.md" if behavior == :invoke
      end

      private

      def show_missing_tailwind_notice
        say "Tailwind CSS not detected. Skipping Tailwind configuration.", :yellow
        say "If you use Tailwind, add these lines to your Tailwind CSS config:", :yellow
        tailwind_source_lines.each do |line|
          say "  #{line}", :yellow
        end
        say_flatpack_install_note
      end

      def missing_tailwind_source_lines(tailwind_content)
        tailwind_source_lines.reject { |line| tailwind_content.include?(line) }
      end

      def inject_tailwind_sources(tailwind_css_path, missing_lines)
        inject_into_file tailwind_css_path, after: "@import \"tailwindcss\";\n" do
          "#{formatted_tailwind_source_block(missing_lines)}\n"
        end
        say "Added RecordingStudioEarlyAccess sources to Tailwind CSS configuration.", :green
        say "Run 'bin/rails tailwindcss:build' to rebuild your CSS.", :green
        say_flatpack_install_note
      end

      def formatted_tailwind_source_block(missing_lines)
        [
          "\n/* Include RecordingStudioEarlyAccess engine views for Tailwind CSS */",
          *missing_lines
        ].join("\n")
      end

      def show_manual_tailwind_notice(missing_lines)
        say "Could not find @import \"tailwindcss\" in your Tailwind config.", :yellow
        say "Please manually add these lines to your Tailwind CSS config:", :yellow
        missing_lines.each do |line|
          say "  #{line}", :yellow
        end
        say_flatpack_install_note
      end

      def say_flatpack_install_note
        say "FlatPack writes its own Tailwind sources. Run `bin/rails generate flat_pack:install`.", :yellow
      end

      def tailwind_source_lines
        [
          '@source "../../vendor/bundle/**/recording_studio_early_access/app/views/**/*.erb";',
          '@source "../../../../../../usr/local/bundle/ruby/**/bundler/gems/' \
          'recording_studio_early_access-*/app/views/**/*.erb";'
        ]
      end
    end
  end
end
