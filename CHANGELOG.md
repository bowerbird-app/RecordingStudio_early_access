# Changelog

## 1.10.0

Development and dummy Gemfiles pin Recording Studio gems and FlatPack to the current latest tags, with `~> major.minor` constraints. Gemspec floors stay `flat_pack >= 0.5.19`, `recording_studio >= 7.15.0`, `< 8.0`, `recording_studio_admin >= 2.15.0`, `< 3.0`, and `recording_studio_external_embed >= 0.6.0`, `< 1.0`. These pins are development and test dependencies. Runtime dependency floors do not change.

Root Gemfile: `flat_pack` `~> 0.5` at `v0.5.42` (was `v0.5.19`), `recording_studio` `~> 7.17` at `v7.17.0` (was `v7.16.1`), `recording_studio_accessible` `~> 0.71` at `v0.71.0` (was `v0.44.1`), `recording_studio_admin` `~> 2.35` at `v2.35.0` (was `v2.25.1`), `recording_studio_cache` `~> 0.11` at `v0.11.0` (was `v0.7.0`), `recording_studio_external_embed` `~> 0.10` at `v0.10.0` (was `v0.6.0`), `recording_studio_logs` `~> 0.10` at `v0.10.0` (was `v0.8.2`), `recording_studio_metrics` `~> 0.12` at `v0.12.0` (was `v0.9.0`), `recording_studio_trashable` `~> 1.4` at `v1.4.0` (was `v0.17.0`), and `recording_studio_orderable` `~> 0.13` at `v0.13.0` (new git pin; Admin 2.34+ requires it and it is not on RubyGems).

Dummy Gemfile: the same Recording Studio and FlatPack tags, plus `recording_studio_root_switchable` `~> 0.23` at `v0.23.0` (was `v0.16.0`) and `recording_studio_orderable` `~> 0.13` at `v0.13.0`.

`view_component` stays `4.25.0`.

### Upgrade

From 1.9.0:

1. Point `recording_studio_early_access` at GitHub tag `v1.10.0`.
2. Point the host GitHub pins at the tags listed above. The gemspec floors stay the same.
3. Hosts that load Recording Studio Admin 2.34 or newer also pin `recording_studio_orderable` at GitHub tag `v0.13.0`. Admin 2.35.0 keeps the `last_30_days` label; no extra host action is required for that label.
4. No new early access migration.

`Signup::Component` arguments are unchanged.

Security: lockfile-only dependency updates (root: `nokogiri` 1.19.7 → 1.20.0, `puma` 8.0.5 → 8.2.1, `rdoc` 8.1.0 → 8.2.0, `simplecov` 1.3.2 → 1.3.3, `debug` 1.11.1 → 1.13.3; dummy: `bootsnap` 1.26.0 → 1.27.1, `kamal` 2.12.0 → 2.13.0, `nokogiri` 1.19.7 → 1.20.0, `puma` 8.0.5 → 8.2.1, `rdoc` 8.1.0 → 8.2.0, `debug` 1.11.1 → 1.13.3).

## 1.9.0

When Recording Studio Notifications 0.32.0 or newer is loaded, a new early access signup sends the optional admin notice `early_access_signup`. The notice goes to admins, uses an optional root, and sits in the system category. Admins can keep each signup as its own notice, or group them daily, every other day, weekly, every two weeks, or monthly. The default cadence is individual. Duplicate and invalid submissions send nothing. A notice failure does not undo the stored email. Hosts without Notifications skip the notice. This gem does not depend on Notifications.

Hosts that want grouped delivery turn it on with `RecordingStudioNotifications.configure { |c| c.rollup_delivery_enabled = true }` and run `recording_studio_notifications:deliver_rollups`. Each admin still chooses cadence on the Notifications settings screen.

### Upgrade

From 1.8.0:

1. Point `recording_studio_early_access` at GitHub tag `v1.9.0`.
2. Leave Notifications unloaded to keep 1.8.0 signup behavior. No new migration.
3. To send the admin notice, load `recording_studio_notifications` 0.32.0 or newer and keep an AdminRoot that Notifications can resolve. Translate `recording_studio_early_access.notifications.early_access_signup` if the host adds a locale.
4. To group notices, set `rollup_delivery_enabled` and schedule `recording_studio_notifications:deliver_rollups`.

`Signup::Component` arguments are unchanged. Duplicate emails still store one row and still show the success dialog.

## 1.8.0

The landing footer can show extra links above privacy and terms. `landing_footer_links` is an array of `{ label:, url: }` hashes. A string or a proc works for each label and URL. A blank label or URL is dropped. `Landing::Component` accepts `footer_links:` the same way it accepts the other landing overrides.

The landing view can emit SEO tags when the host loads Recording Studio Publishable 1.14.0 or newer. Set `landing_seo_title` or `landing_seo_description`. The view then calls `seo_head_tags` with `canonical_url: "/"`. Leave both unset and the head stays as it was. This gem does not depend on Publishable.

The gemspec requires Recording Studio `>= 7.15.0`, `< 8.0` and FlatPack `>= 0.5.19`. Core 7.15 reads `:document_title` for `<title>`. Core 7.16 requires FlatPack 0.5.19.

### Upgrade

From 1.7.0:

1. Point `recording_studio_early_access` at GitHub tag `v1.8.0`.
2. Point `recording_studio` at GitHub tag `v7.16.1` or any 7.15.0+ release below 8.0. The gemspec requires `>= 7.15.0`, `< 8.0`.
3. Point `flat_pack` at GitHub tag `v0.5.19`. The gemspec requires `flat_pack >= 0.5.19`.
4. Rebuild Tailwind with `bin/rails tailwindcss:build`.
5. Set `landing_footer_links` when the landing page should show extra footer links. A string is stored. A proc runs in the view.
6. Set `landing_seo_title` or `landing_seo_description` only when Publishable is loaded and the landing page should emit those tags. A string is stored. A proc runs in the view.

`Signup::Component` arguments are unchanged. Privacy and terms links still render when their URLs are set.

## 1.7.0

The public form's email field and submit button use Flatpack's large size. The embeddable widget and the landing page share that form.

### Upgrade

From 1.6.0:

1. Point `recording_studio_early_access` at GitHub tag `v1.7.0`.
2. Point `flat_pack` at GitHub tag `v0.3.8`. The gemspec requires `flat_pack >= 0.3.8`.
3. Rebuild Tailwind with `bin/rails tailwindcss:build` so `px-[var(--control-padding-x-lg)]` and `py-[var(--control-padding-y-lg)]` are generated. If the host copied `flat_pack/application.css` by hand, copy it again so `.fp-control-size-lg` is present. Do not rerun `flat_pack:install` unless the host copied `variables.css` by hand. Copy `--control-padding-*`, `--control-font-size-*`, and `--control-line-height` if it did.

`Signup::Component` arguments are unchanged. On a wide screen the field and the button still sit on one line. On a narrow screen they still stack, each full width.

## 1.6.0

The video dialog has no padding. The picture meets the rounded corners. There is no heading. The play button text names the dialog for assistive technology and is not shown.

`landing_video_title=` still accepts a value so an existing initializer does not raise. It does nothing and logs a deprecation warning. The reader is removed. `video_title:` on `Landing::Component` does the same.

### Upgrade

From 1.5.0:

1. Point `recording_studio_early_access` at GitHub tag `v1.6.0`.
2. Point `flat_pack` at GitHub tag `v0.3.7`. The gemspec requires `flat_pack >= 0.3.7`.
3. Leave Tailwind as it is. This release does not add utility classes. Rebuild with `bin/rails tailwindcss:build` only when you change early access classes in the host.
4. Delete `config.landing_video_title` and `video_title:` on `Landing::Component`. The dialog name is `landing_video_button_text`.

## 1.5.0

The landing page can play a portrait video on a phone. `landing_mobile_video_url` is optional. When it is unset, `landing_video_url` still plays on every screen, matching 1.4.0.

Set both and a screen up to 767px wide plays the mobile URL. A wider screen plays `landing_video_url`. Set only the mobile URL and that player is used on every screen. The dialog mounts one player when it opens and removes it when it closes. A direct `.mp4` or `.webm` on the mobile setting uses a 9:16 frame. YouTube Shorts and a portrait Vimeo video keep their own ratio. The portrait frame is width-capped so it fits in the dialog.

### Upgrade

From 1.4.0:

1. Point `recording_studio_early_access` at GitHub tag `v1.5.0`.
2. Rebuild Tailwind with `bin/rails tailwindcss:build`.
3. Set `landing_mobile_video_url`, or pass `mobile_video_url:` to `Landing::Component`, when a phone should play a different video. A string is stored. A proc runs in the view.
4. Leave the new setting unset to keep the 1.4.0 behavior.

## 1.4.0

The landing page can include a play button above the headline. It opens a Flatpack modal. YouTube and Vimeo URLs render through `recording_studio_external_embed` 0.6.0. A direct `.mp4` or `.webm` URL uses the browser player. The player is added when the dialog opens and removed when it closes. With no `landing_video_url`, the page matches 1.3.0.

### Upgrade

From 1.3.0:

1. Point `recording_studio_early_access` at GitHub tag `v1.4.0`.
2. Point `flat_pack` at GitHub tag `v0.3.6`. The gemspec requires `flat_pack >= 0.3.6`.
3. Add `recording_studio_external_embed` at GitHub tag `v0.6.0` (`>= 0.6.0`, `< 1.0`). Do not mount that engine for this feature.
4. Rebuild Tailwind with `bin/rails tailwindcss:build`.
5. Set `landing_video_url`, and optionally `landing_video_button_text` and `landing_video_title`. A string is stored. A proc runs in the view. The same is true for a proc passed as a `Landing::Component` keyword.
6. If you set `frame-src` in a content security policy, allow `https://www.youtube-nocookie.com` and `https://player.vimeo.com`.

## 1.3.0

A valid email opens a dialog. The form stays on the page with the address cleared. The dialog title defaults to "You're on the list". The message is "We'll send you updates and let you know when early access becomes available." The landing page uses the bundled hero. The landing column cancels the layout's top and bottom padding by the same amount. `recording_studio_admin` is allowed from 2.15.0 up to, but not including, 3.0.

### Upgrade

From 1.2.0:

1. Point `recording_studio_early_access` at GitHub tag `v1.3.0`.
2. Point `flat_pack` at GitHub tag `v0.3.5`. The gemspec requires `flat_pack >= 0.3.5`. If you copied `flat_pack/variables.css` by hand, set `--form-control-padding-y` to `round(nearest, calc(var(--space-2) * var(--density)), 1px)`.
3. Rebuild Tailwind with `bin/rails tailwindcss:build`.
4. Set `success_title` or `landing_success_title` when you want a different title. A string is stored. A proc runs in the view.
5. Admin 2.25 is inside the gemspec range (`>= 2.15.0`, `< 3.0`). Drop a Bundler override that existed only to get past `< 2.20.0`.
6. The landing page shows `recording_studio_early_access/hero.jpg` unless you set `landing_background_image`. A string or a proc replaces it. `nil` keeps the plain surface. Delete a host copy that only existed to supply this image.

The other form arguments are unchanged. Invalid emails still show the error on the field. The engine registers its importmap. A second copy of that pin replaces it. Delete a copied signup template so the dialog can render.

## 1.2.0

The engine root is a public early access page. It is one screen, with a title, a short line of support, the email form, and optional privacy and terms links.

### Upgrade

From 1.1.0:

1. Point `recording_studio_early_access` at GitHub tag `v1.2.0`.
2. Set any `landing_*` options in the initializer. Strings are used as stored. A proc runs in the view. From the engine view, call host routes through `main_app`.
3. Open the engine root, or add `root to: "recording_studio_early_access/landing#show"` when that page should be the site root. Keep the engine mounted so the form can post.
4. Rebuild Tailwind with `bin/rails tailwindcss:build`.

`Signup::Component` arguments are unchanged. The new page passes `heading: nil`, `description: nil`, and `card: false`.

## 1.1.0

The public form's email field and submit button are pills.

### Upgrade

From 1.0.0:

1. Depend on `flat_pack` `>= 0.3.4` (GitHub tag `v0.3.4`). Recording Studio Admin 2.19.1 already allows that range.
2. Rebuild Tailwind (`bin/rails tailwindcss:build`) so `rounded-[var(--form-control-round-radius)]` and `rounded-[var(--button-round-border-radius)]` are generated. `--form-control-round-radius` ships in `flat_pack/variables`. Do not rerun `flat_pack:install` unless the host copied that file by hand.
3. Delete a copied `flat_pack/heroicons` importmap pin. Flatpack 0.2.0 renders icons on the server and removed `heroicons.js`.
4. Delete copied TipTap pins, or add the `?deps=` query and `preload: false` from the current Flatpack engine importmap. A host copy is drawn after the engine and replaces those pins.

`Signup::Component` arguments are unchanged. `heading: nil`, `description: nil`, and `card: false` still hide those parts. The field and button still sit on one line on a wide screen and stack on a narrow one.

## 1.0.0

First release of early access collection.

Host apps can embed a public form that stores one email address per person, and staff can review those addresses in Recording Studio Admin. On a wide screen the email field and button sit on one line. On a narrow screen they stack. Hosts can hide the heading and description, and render the field and button without the card.

### Upgrade

There is no previous release of this gem. Install it with the steps in the README.

Hosts moving off the addon template should:

1. Depend on `recording_studio_admin` v2.19.1 and `recording_studio_logs` v0.8.2.
2. Copy the engine migration and run it. The new table is `recording_studio_early_access_registrations` (`email`, `created_at`, `updated_at`, unique index on `email`).
3. Mount the engine, mount Recording Studio Admin, add an `AdminRoot` recordable, and grant staff on that root with `create_root_recording!`.
4. Render `RecordingStudioEarlyAccess::Signup::Component` on the public page. Use `RecordingStudioEarlyAccess.enabled?` when the page should show login and signup instead.
5. Rebuild Tailwind so the form and admin screens include FlatPack styles.

The gem does not create user accounts and does not change host authentication.

Development and the dummy app lock patched versions of `rack`, `websocket-driver`, `websocket-extensions`, `net-ssh`, and `puma`. `.ruby-version` is 3.3.14.
