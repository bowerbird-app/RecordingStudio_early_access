# frozen_string_literal: true

source "https://rubygems.org"

# Specify your gem's dependencies in recording_studio_early_access.gemspec
gemspec

# These gems are not on RubyGems. Pin the GitHub tag so Bundler does not look there.
# The gemspec requires flat_pack >= 0.5.19 and recording_studio_external_embed >= 0.6.0, < 1.0.
gem "flat_pack", github: "bowerbird-app/flatpack", tag: "v0.5.19"
gem "recording_studio", github: "bowerbird-app/RecordingStudio", tag: "v7.16.1"
gem "recording_studio_accessible", github: "bowerbird-app/RecordingStudio_accessible", tag: "v0.44.1"
gem "recording_studio_admin", github: "bowerbird-app/RecordingStudio_admin", tag: "v2.25.1"
gem "recording_studio_cache", github: "bowerbird-app/RecordingStudio_cache", tag: "v0.7.0"
gem "recording_studio_external_embed", github: "bowerbird-app/RecordingStudio_external_embed", tag: "v0.6.0"
gem "recording_studio_logs", github: "bowerbird-app/RecordingStudio_logs", tag: "v0.8.2"
gem "recording_studio_metrics", github: "bowerbird-app/RecordingStudio_metrics", tag: "v0.9.0"
gem "recording_studio_trashable", github: "bowerbird-app/RecordingStudio_trashable", tag: "v0.17.0", require: false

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
