# Recording Studio kit pins

Copied addons start on Recording Studio 7.

- Gemspec: `add_dependency "recording_studio", ">= 7.15.0", "< 8.0"`
- Dummy GitHub tags: Recording Studio `v7.17.0`, Accessible `v0.71.0`, Trashable `v1.4.0`, Root Switchable `v0.23.0`, Metrics `v0.12.0`, Cache `v0.11.0`, Orderable `v0.13.0`, FlatPack `v0.5.42`, External Embed `v0.10.0`
- Root Gemfile pins Recording Studio `v7.17.0`, FlatPack `v0.5.42`, External Embed `v0.10.0`, and Orderable `v0.13.0`. FlatPack, External Embed, and Orderable are not on RubyGems. The gemspec requires `flat_pack >= 0.5.19` and `recording_studio_external_embed >= 0.6.0`, `< 1.0`. Core 7.16 also depends on FlatPack `>= 0.5.19`. Admin 2.34 and newer require Orderable.
- Authenticated dummy layout: `recording_studio_layout`, which resolves to Recording Studio's default layout (FlatPack page layout and top nav)
- Hooks and BaseService come from core. Do not copy them into a new addon.
- Recordable declarations remain required
- `root_recording_for` only finds a root. Create one with `create_root_recording!(recordable, actor:)`.
- Set `config.authorize_write`. Do not set `allow_unauthorized_writes`.
- Optional example mixin: `include RecordingStudio::Capabilities::Example.to(**opts)` wraps `RecordingStudio::Capabilities.include_for`. Installing the gem does not enable it globally.
