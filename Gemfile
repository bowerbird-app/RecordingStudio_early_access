# frozen_string_literal: true

source "https://rubygems.org"

# Specify your gem's dependencies in recording_studio_early_access.gemspec
gemspec

# These gems are not on RubyGems. Pin the GitHub tag so Bundler does not look there.
# The gemspec requires flat_pack >= 0.5.19 and recording_studio_external_embed >= 0.6.0, < 1.0.
gem "flat_pack", "~> 0.5", github: "bowerbird-app/flatpack", tag: "v0.5.42"
gem "recording_studio", "~> 7.17", github: "bowerbird-app/RecordingStudio", tag: "v7.17.0"
gem "recording_studio_accessible", "~> 0.71", github: "bowerbird-app/RecordingStudio_accessible", tag: "v0.71.0"
gem "recording_studio_admin", "~> 2.35", github: "bowerbird-app/RecordingStudio_admin", tag: "v2.35.0"
gem "recording_studio_cache", "~> 0.11", github: "bowerbird-app/RecordingStudio_cache", tag: "v0.11.0"
gem "recording_studio_external_embed", "~> 0.10", github: "bowerbird-app/RecordingStudio_external_embed", tag: "v0.10.0"
gem "recording_studio_logs", "~> 0.10", github: "bowerbird-app/RecordingStudio_logs", tag: "v0.10.0"
gem "recording_studio_metrics", "~> 0.12", github: "bowerbird-app/RecordingStudio_metrics", tag: "v0.12.0"
# Admin 2.34+ requires Orderable. GitHub-only; not on RubyGems.
gem "recording_studio_orderable", "~> 0.13", github: "bowerbird-app/RecordingStudio_orderable", tag: "v0.13.0"
gem "recording_studio_trashable", "~> 1.4", github: "bowerbird-app/RecordingStudio_trashable",
                                            tag: "v1.4.0", require: false

gem "devise"
gem "puma"
gem "sprockets-rails"

group :development, :test do
  gem "debug"
  gem "minitest-mock"
  gem "simplecov", require: false
end

group :development do
  gem "rubocop", require: false
  gem "rubocop-rails", require: false
end
