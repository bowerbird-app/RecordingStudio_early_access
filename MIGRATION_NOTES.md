# Migration Notes

## Current Requirements

- Ruby 3.3 or newer
- Rails 8.1 or newer
- Recording Studio 7 (`>= 7.15.0, < 8.0` in the gemspec; dummy GitHub tag `v7.17.0`)
- Accessible dummy tag `v0.71.0`, Trashable dummy tag `v1.4.0` (`require: false`), Root Switchable dummy tag `v0.23.0`, Metrics dummy tag `v0.12.0`, Cache dummy tag `v0.11.0`, and Orderable dummy tag `v0.13.0`
- FlatPack `v0.5.42` in the root Gemfile and the dummy Gemfile. The gemspec requires `flat_pack >= 0.5.19`
- `recording_studio_external_embed` `v0.10.0` (`>= 0.6.0`, `< 1.0` in the gemspec) for the optional landing video
- Public RubyGems and GitHub access for dependency installation

## Verification

Install both bundles and run the complete gem and dummy app test path:

```bash
bundle install
BUNDLE_GEMFILE=test/dummy/Gemfile bundle install
bundle exec rake test:all
```

Run the dummy app from its directory for browser verification:

```bash
cd test/dummy
bin/dev
```

Use the [FlatPack repository](https://github.com/bowerbird-app/flatpack) and the live FlatPack demo linked from the top-level README for current component documentation.
