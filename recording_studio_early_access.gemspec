# frozen_string_literal: true

require_relative "lib/recording_studio_early_access/version"

Gem::Specification.new do |spec|
  spec.name        = "recording_studio_early_access"
  spec.version     = RecordingStudioEarlyAccess::VERSION
  spec.authors     = ["Bowerbird"]
  spec.homepage    = "https://github.com/bowerbird-app/RecordingStudio_early_access"
  spec.summary     = "Collect early access email addresses and review them in Recording Studio Admin"
  spec.description = "A Recording Studio addon that lets a host app collect pre-launch email addresses " \
                     "and review, search, remove, and export them in Recording Studio Admin."
  spec.license     = "MIT"
  spec.required_ruby_version = ">= 3.3.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/bowerbird-app/RecordingStudio_early_access"
  spec.metadata["changelog_uri"] = "https://github.com/bowerbird-app/RecordingStudio_early_access/blob/main/CHANGELOG.md"
  spec.metadata["rubygems_mfa_required"] = "true"

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{app,config,db,lib}/**/*", "MIT-LICENSE", "Rakefile", "README.md"].reject do |path|
      path == ".cursor" || path.start_with?(".cursor/")
    end
  end

  spec.add_dependency "csv"
  spec.add_dependency "flat_pack", ">= 0.5.19"
  spec.add_dependency "rails", "~> 8.1.0"
  spec.add_dependency "recording_studio", ">= 7.15.0", "< 8.0"
  spec.add_dependency "recording_studio_admin", ">= 2.15.0", "< 3.0"
  spec.add_dependency "recording_studio_external_embed", ">= 0.6.0", "< 1.0"
end
