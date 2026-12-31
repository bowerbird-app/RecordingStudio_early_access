# Early access

Collect email addresses before launch, and review them in Recording Studio Admin.

People submit an email from a form you embed on a public page. The gem stores one row per email address. It does not create accounts, send email to the person who signed up, or change how people sign in. When Recording Studio Notifications is loaded, a new signup can notify admins.

## Install

Add the gem and the Recording Studio Admin stack to the host `Gemfile`. These gems are not on RubyGems:

```ruby
gem "recording_studio_early_access", "~> 1.10", github: "bowerbird-app/RecordingStudio_early_access", tag: "v1.10.0"
gem "recording_studio", "~> 7.17", github: "bowerbird-app/RecordingStudio", tag: "v7.17.0"
gem "recording_studio_admin", "~> 2.35", github: "bowerbird-app/RecordingStudio_admin", tag: "v2.35.0"
gem "recording_studio_orderable", "~> 0.13", github: "bowerbird-app/RecordingStudio_orderable", tag: "v0.13.0"
gem "recording_studio_logs", "~> 0.10", github: "bowerbird-app/RecordingStudio_logs", tag: "v0.10.0"
gem "recording_studio_external_embed", "~> 0.10", github: "bowerbird-app/RecordingStudio_external_embed", tag: "v0.10.0"
gem "flat_pack", "~> 0.5", github: "bowerbird-app/flatpack", tag: "v0.5.42"
```

Then:

```bash
bundle install
bin/rails generate recording_studio_early_access:install
bin/rails generate recording_studio_early_access:migrations
bin/rails db:migrate
bin/rails generate flat_pack:install
```

Mount the engine if the install generator did not:

```ruby
mount RecordingStudioEarlyAccess::Engine, at: "/recording_studio_early_access"
```

Tailwind has to scan the gem so the form and the admin screens pick up utility classes. FlatPack writes its own sources when you run `bin/rails generate flat_pack:install`. Add the early access sources next to them:

```css
@source "../../vendor/bundle/**/recording_studio_early_access/app/views/**/*.erb";
@source "../../vendor/bundle/**/recording_studio_early_access/app/components/**/*.erb";
```

Rebuild CSS with `bin/rails tailwindcss:build`.

## Configuration

Early access collection is on by default. Turn it off in `config/initializers/recording_studio_early_access.rb`:

```ruby
RecordingStudioEarlyAccess.configure do |config|
  config.enabled = false
end
```

`RecordingStudioEarlyAccess.enabled?` is the check hosts should use. When it is false, the public form renders nothing and new submissions return 404. Addresses already collected stay available in Recording Studio Admin.

The gem does not change the host's authentication.

## Embed the form

Render the component where a login or signup button would have been:

```erb
<%= render RecordingStudioEarlyAccess::Signup::Component.new %>
```

The email field and the button sit on one line on a wide screen and stack, each full width, on a narrow screen. Both are large pills. Flatpack's `size: :lg` sets that height on the field and the button. The field uses the placeholder "Email address" and keeps that name for assistive technology, without a visible label.

The form posts inside a Turbo Frame, so the page does not reload. The host page needs Turbo, which Rails provides when `application.js` imports `@hotwired/turbo-rails`. A valid email, including one that was already submitted, opens a dialog. The title defaults to "You're on the list", and the success message is the sentence under it. Done, the close control, Escape, and the backdrop all dismiss the dialog. The form stays where it was, with the email field cleared. An empty or invalid email shows the error on the field and does not open the dialog. Submitting the same address twice stores one row and shows the same dialog.

A public page can show the form only while collection is on, and show login and signup otherwise:

```erb
<% if RecordingStudioEarlyAccess.enabled? %>
  <%= render RecordingStudioEarlyAccess::Signup::Component.new %>
<% else %>
  <%= render FlatPack::Button::Component.new(text: "Log in", href: new_user_session_path, style: :primary) %>
  <%= render FlatPack::Button::Component.new(text: "Sign up", href: new_user_registration_path, style: :secondary) %>
<% end %>
```

Use your own login and signup paths. The gem does not provide them.

## Customise the text

```erb
<%= render RecordingStudioEarlyAccess::Signup::Component.new(
  heading: "Join the list",
  description: "We will write when it opens.",
  button_text: "Join",
  success_title: "You're in",
  success_message: "You are on the list."
) %>

<%= render RecordingStudioEarlyAccess::Signup::Component.new(heading: nil, description: nil, card: false) %>
```

Pass `heading: nil` (or `""`) to hide the heading, `description: nil` to hide the description, and `card: false` to render the field and button without the card. A blank heading and `card: false` stay in place after the form is submitted. Those arguments are the same on the landing page. The defaults are:

- Heading: Get early access
- Description: Be among the first to get access when we launch.
- Button: Get early access
- Success title: You're on the list
- Success: We'll send you updates and let you know when early access becomes available.

## Landing page

The engine root is a single public page. Mount the engine and open that path. A mount at `/early_access` serves the page at `/early_access`.

```ruby
mount RecordingStudioEarlyAccess::Engine, at: "/early_access"
```

`RecordingStudioEarlyAccess.landing_path` returns that URL, the same way `registrations_path` and `export_registrations_path` do.

To use the page as the site root, point the host root at the engine action. Leave the engine mounted as well, so the form still has a place to post.

```ruby
root to: "recording_studio_early_access/landing#show"
mount RecordingStudioEarlyAccess::Engine, at: "/early_access"
```

The page uses Recording Studio's default layout, full width, and the bundled hero. The column is a title, one line of support, and the same large email field with its button. The title stays centered. The title, subtitle, and footer links use the backdrop text color. The email field keeps the normal surface color, so the address and its placeholder stay readable on the pill. The success dialog is Flatpack's modal. Opening it moves the dialog to the document body, so the title and the message use the modal surface color. Footer links sit at the bottom when `landing_footer_links` has a label and a URL. Privacy and terms links sit under those when their URLs are set. With no footer links and neither legal URL set, that footer is left out.

Set the copy in the initializer. A string is used as stored. A proc runs in the view, so it can call a route helper. From the engine view, host routes go through `main_app`.

```ruby
RecordingStudioEarlyAccess.configure do |config|
  config.landing_title = "Get early access"
  config.landing_subtitle = "Be among the first to get access when we launch."
  config.landing_button_text = "Get early access"
  config.landing_success_title = "You're on the list"
  config.landing_success_message = "We'll send you updates and let you know when early access becomes available."
  config.landing_privacy_label = "Privacy Statement"
  config.landing_terms_label = "Terms & Conditions"
  config.landing_privacy_url = -> { main_app.privacy_path }
  config.landing_terms_url = -> { main_app.terms_path }
  config.landing_footer_links = [
    { label: "Help", url: -> { main_app.help_path } },
    { label: "Press Center", url: -> { main_app.press_path } }
  ]
  config.landing_seo_title = "Get early access"
  config.landing_seo_description = "Be among the first to get access when we launch."
  config.landing_video_url = "https://www.youtube.com/watch?v=VIDEO_ID"
  config.landing_mobile_video_url = "https://www.youtube.com/shorts/VIDEO_ID"
  config.landing_video_button_text = "Watch video"
end
```

The bundled image is `recording_studio_early_access/hero.jpg`. Leave `landing_background_image` unset to use it. A string is an asset path or a URL passed to `recording_studio_background_image`. A proc runs in the view. `nil` leaves the page on the normal surface. Privacy and terms URLs default to `nil`. `landing_footer_links` defaults to `[]`. Each entry is a hash with `label` and `url`. String or symbol keys both work. A label or URL can be a string or a proc. A blank label or URL drops that entry. `landing_seo_title` and `landing_seo_description` default to `nil`. When either is present and the host view responds to `seo_head_tags`, the landing view calls that helper with `canonical_url: "/"`. That helper ships with Recording Studio Publishable 1.14.0 or newer. This gem does not depend on Publishable. Leave both SEO settings unset and the head stays unchanged. A site name and logo belong on the host layout, not on this page.

Leave both video settings unset and the page has no play button. `landing_video_url` is the wide-screen player. `landing_mobile_video_url` is the player for a screen up to 767px wide. Set only one and that player is used on every screen. Set both and the dialog mounts the player that matches the screen. One player is mounted when the dialog opens, and it is removed when the dialog closes. A YouTube or Vimeo URL is rendered by `recording_studio_external_embed`. YouTube Shorts and a portrait Vimeo video keep the ratio reported for that video. A direct `http`, `https`, or site path ending in `.mp4` or `.webm` uses the browser player. That file is 16:9 for `landing_video_url` and 9:16 for `landing_mobile_video_url`. Any other value is ignored. A portrait player is width-capped so the whole frame fits in the dialog. The video dialog has no padding, so the picture meets the rounded corners. `landing_video_button_text` defaults to "Watch video". That text names the video dialog for assistive technology and is not shown. `landing_video_title=` does nothing and logs a deprecation warning. `video_title:` on `Landing::Component` does the same. A string is stored. A proc runs in the view, including a proc passed as a `Landing::Component` keyword (`video_url:` or `mobile_video_url:`).

You can change the page in three ways.

1. Set the options above and keep the gem view.
2. Render `RecordingStudioEarlyAccess::Landing::Component` with your own arguments. A keyword you pass replaces that setting. A keyword you omit uses the initializer.
3. Override `app/views/recording_studio_early_access/landing/show.html.erb` in the host app. Rails looks there before the engine.

The landing view calls `recording_studio_page_width(:full)` and, when an image is set, `recording_studio_background_image`. The component is the column and the footer. It renders `Signup::Component` with no heading, no description, and no card.

Rebuild Tailwind after you mount the page so the landing utilities are generated. The `@source` lines in Install already cover the engine views and components.

The page does not require a signed-in person. It skips host sign-in and root resolution when those callbacks are present.

## Recording Studio Admin

Staff review addresses in Site Admin. The host needs an admin root, a grant for each staff member, and the admin engine mounted. This gem registers the Early access section. It does not grant access by itself.

```ruby
mount RecordingStudioAccessible::Engine, at: "/admin/access"
recording_studio_admin_for :admin, at: "/admin"
```

```ruby
RecordingStudioAdmin.configure do |config|
  config.audit_log_model = nil
  config.default_mount_path = "/admin"
  config.access_recording_resolver = proc { RecordingStudioAccessible.admin_root }
  config.current_root_recording_resolver = proc { RecordingStudioAccessible.admin_root }
end

RecordingStudioAccessible.configure do |config|
  config.admin_root_resolver = proc do
    RecordingStudio::Recording.kept.find_by(recordable_type: "AdminRoot", parent_recording_id: nil)
  end
end
```

`audit_log_model = nil` skips the admin audit log table. Set a model name instead if the host already uses Recording Studio Logs.

Register the admin root as a recordable and enable the section on that model only:

```ruby
class AdminRoot < ApplicationRecord
  recording_studio_recordable label: "Admin", root: true
  include RecordingStudioAdmin::AllowsAdminSections
  RecordingStudio.enable_capability(:accessible, on: self)

  recording_studio_admin_sections { section :early_access }
end
```

Create the root and grant the first staff member with `create_root_recording!` and `RecordingStudioAccessible.bootstrap_owner_access!`. Later staff get an admin grant on that same root. People who can open Site Admin can see the count and the list. Removing an address and downloading the CSV require an admin grant. Signed-out requests to those actions return 401. Signed-in people without access get 403.

The Early access section shows how many people are waiting, the email addresses and the dates they registered, a search box, a remove action, and a CSV download. Search uses the admin Stimulus controllers. The admin install generator pins them. Add this line to `config/importmap.rb` if that generator has not run:

```ruby
pin_all_from RecordingStudioAdmin::Engine.root.join("app/javascript/recording_studio_admin/controllers"), under: "controllers/recording_studio_admin", to: "recording_studio_admin/controllers", preload: false
```

Registered addresses are not available on any public route.

## Admin signup notices

Notifications is optional. Do not add it to this gem's gemspec. Load `recording_studio_notifications` 0.32.0 or newer in the host when admins should hear about a new signup.

On boot the engine registers `early_access_signup` when Notifications responds to `notify_admin` and `register_notification_type`. The type is for admins, uses an optional root, and belongs to the system category. Available channels are the ones Notifications already registered, plus in-app, email, and push. The body uses the signup email.

A new row calls `RecordingStudioNotifications.notify_admin` after the write commits. The idempotency key is `early-access-signup/<id>`. The notice links to the Early access admin screen when Admin can resolve `early_access_registrations`. A duplicate email, an invalid email, or a rolled-back write sends nothing. If `notify_admin` raises, the public signup still succeeds and the error is logged.

Admins choose channels and cadence on the Notifications settings screen. Allowed cadences are individual, daily, every other day, weekly, every two weeks, and monthly. The default is individual. There is no required cadence. Hosts that want grouped delivery enable it and run the Notifications rollup task:

```ruby
RecordingStudioNotifications.configure do |config|
  config.rollup_delivery_enabled = true
end
```

```bash
bin/rails recording_studio_notifications:deliver_rollups
```

Without Notifications, or without an AdminRoot that Notifications can resolve, signup still stores the email and writes no notice.

## Dependencies

Tested with:

- recording_studio v7.17.0 (`>= 7.15.0`, `< 8.0` in the gemspec)
- flat_pack v0.5.42 (`flat_pack >= 0.5.19` in the gemspec)
- recording_studio_external_embed v0.10.0 (`>= 0.6.0`, `< 1.0` in the gemspec)
- recording_studio_admin v2.35.0
- recording_studio_orderable v0.13.0
- recording_studio_logs v0.10.0
- recording_studio_accessible v0.71.0
- recording_studio_trashable v1.4.0
- recording_studio_root_switchable v0.23.0
- recording_studio_metrics v0.12.0
- recording_studio_cache v0.11.0

The gemspec allows Admin 2.x (`>= 2.15.0`, `< 3.0`). This app is tested with 2.35.0. Admin 2.34 and newer need `recording_studio_orderable`.

Admin signup notices need Recording Studio Notifications `>= 0.32.0` when the host wants them. That gem is optional and is not a dependency of this gemspec.

## Upgrade

### 1.10.0

Development and dummy pins moved to the current Recording Studio and FlatPack tags. Gemspec floors stay the same.

From 1.9.0:

1. Point `recording_studio_early_access` at GitHub tag `v1.10.0`.
2. Point `recording_studio` at GitHub tag `v7.17.0` or another 7.15.0+ release below 8.0. The gemspec requires `recording_studio >= 7.15.0`, `< 8.0`.
3. Point `flat_pack` at GitHub tag `v0.5.42`. The gemspec requires `flat_pack >= 0.5.19`.
4. Point `recording_studio_admin` at GitHub tag `v2.35.0` and pin `recording_studio_orderable` at GitHub tag `v0.13.0`. Admin 2.34 and newer require Orderable.
5. Point `recording_studio_external_embed` at GitHub tag `v0.10.0`. The gemspec requires `>= 0.6.0`, `< 1.0`.
6. Rebuild Tailwind with `bin/rails tailwindcss:build`.

`Signup::Component` arguments are unchanged.

### 1.9.0

A new early access signup can notify admins through Recording Studio Notifications.

From 1.8.0:

1. Point `recording_studio_early_access` at GitHub tag `v1.9.0`.
2. Leave Notifications unloaded to keep 1.8.0 signup behavior. No new migration.
3. To send the admin notice, load `recording_studio_notifications` 0.32.0 or newer and keep an AdminRoot that Notifications can resolve.
4. To group notices, set `RecordingStudioNotifications.configure { |c| c.rollup_delivery_enabled = true }` and run `recording_studio_notifications:deliver_rollups`.

`Signup::Component` arguments are unchanged.

### 1.8.0

The landing footer can show extra links. Optional SEO tags use Publishable when that gem is loaded.

From 1.7.0:

1. Point `recording_studio_early_access` at GitHub tag `v1.8.0`.
2. Point `recording_studio` at GitHub tag `v7.16.1` or another 7.15.0+ release below 8.0. The gemspec requires `recording_studio >= 7.15.0`, `< 8.0`. Core 7.15 reads `:document_title` for `<title>`.
3. Point `flat_pack` at GitHub tag `v0.5.19`. The gemspec requires `flat_pack >= 0.5.19`. Core 7.16 requires that floor.
4. Rebuild Tailwind with `bin/rails tailwindcss:build`.
5. Set `landing_footer_links` when the page should show extra footer links. Pass `footer_links:` to `Landing::Component` to override the initializer.
6. Set `landing_seo_title` or `landing_seo_description` when Publishable 1.14.0 or newer is loaded and the landing page should emit those tags.

Leave the new settings unset to keep the 1.7.0 page and head. `Signup::Component` arguments are unchanged.

### 1.7.0

The email field and the submit button use Flatpack's large size. The widget and the landing page share that form.

From 1.6.0:

1. Point `recording_studio_early_access` at GitHub tag `v1.7.0`.
2. Point `flat_pack` at GitHub tag `v0.3.8`. The gemspec requires `flat_pack >= 0.3.8`.
3. Rebuild Tailwind with `bin/rails tailwindcss:build` so `px-[var(--control-padding-x-lg)]` and `py-[var(--control-padding-y-lg)]` are generated. If the host copied `flat_pack/application.css` by hand, copy it again so `.fp-control-size-lg` is present. Do not rerun `flat_pack:install` unless the host copied `variables.css` by hand. Copy `--control-padding-*`, `--control-font-size-*`, and `--control-line-height` if it did.

`Signup::Component` arguments are unchanged. On a wide screen the field and the button still sit on one line. On a narrow screen they still stack, each full width.

### 1.6.0

The video dialog has no padding. The picture meets the rounded corners. There is no heading. The play button text names the dialog for assistive technology and is not shown.

From 1.5.0:

1. Point `recording_studio_early_access` at GitHub tag `v1.6.0`.
2. Point `flat_pack` at GitHub tag `v0.3.7`. The gemspec requires `flat_pack >= 0.3.7`.
3. Leave Tailwind as it is. This release does not add utility classes. Rebuild with `bin/rails tailwindcss:build` only when you change early access classes in the host.
4. Delete `config.landing_video_title` and `video_title:` on `Landing::Component`. The setter still runs and logs a deprecation warning. The dialog name is `landing_video_button_text`.

### 1.5.0

A phone can play a different video from the wide screen. Hosts that leave `landing_mobile_video_url` unset see the same page as 1.4.0.

From 1.4.0:

1. Point `recording_studio_early_access` at GitHub tag `v1.5.0`.
2. Rebuild Tailwind with `bin/rails tailwindcss:build` so `aspect-[9/16]` is generated.
3. Set `landing_mobile_video_url` when a screen up to 767px wide should play another video. A string is stored. A proc runs in the view. The same is true for `mobile_video_url:` on `Landing::Component`.
4. Leave `landing_mobile_video_url` unset to keep the 1.4.0 player on every screen.

No other gem changes. `Signup::Component` arguments are unchanged.

### 1.4.0

The landing page can play a video. Hosts that do not set `landing_video_url` see the same page as 1.3.0.

From 1.3.0:

1. Point `recording_studio_early_access` at GitHub tag `v1.4.0`.
2. Point `flat_pack` at GitHub tag `v0.3.6`. The gemspec requires `flat_pack >= 0.3.6`.
3. Add `recording_studio_external_embed` from GitHub tag `v0.6.0`. The gemspec requires `>= 0.6.0`, `< 1.0`. It is not on RubyGems. You do not need to mount that engine. Loading this gem registers the embed helper.
4. Rebuild Tailwind with `bin/rails tailwindcss:build`.
5. Set `landing_video_url` when you want a play button. A YouTube or Vimeo URL is rendered by `recording_studio_external_embed`. An `http`, `https`, or site path ending in `.mp4` or `.webm` uses a `<video>` element. Leave the setting unset, or set a URL this gem does not accept, and the button is left out.
6. If the host content security policy sets `frame-src`, allow `https://www.youtube-nocookie.com` and `https://player.vimeo.com`. Direct files are loaded from the URL you configured.

`Signup::Component` arguments are unchanged. A proc passed as a keyword to `Landing::Component` now runs in the view, the same way a `landing_*` proc in the initializer does.

### 1.3.0

A valid email opens a Flatpack dialog. The form stays on the page, and the email field is cleared when the dialog closes.

From 1.2.0:

1. Point `recording_studio_early_access` at GitHub tag `v1.3.0`.
2. Point `flat_pack` at GitHub tag `v0.3.5`. The gemspec requires `flat_pack >= 0.3.5`. `--form-control-padding-y` is `round(nearest, calc(var(--space-2) * var(--density)), 1px)`, so a single-line field lines up with a medium button. If you copied `flat_pack/variables.css` by hand, update that token. The gem stylesheet already has it.
3. Rebuild Tailwind with `bin/rails tailwindcss:build`.
4. Set `success_title` on `Signup::Component`, or `landing_success_title` in the initializer, when the default "You're on the list" is not the title you want. A string is stored. A proc runs in the view, the same way `landing_success_message` does.

The default message is "We'll send you updates and let you know when early access becomes available." The landing page shows the bundled hero. Set `landing_background_image` to a path or a proc to replace it, or to `nil` to keep the plain surface. Delete a host image that only existed to supply this backdrop. The gemspec allows `recording_studio_admin` `>= 2.15.0`, `< 3.0`. Drop a Bundler override that existed only to pass `< 2.20.0`. A `success_message` you already set stays as you set it. `heading`, `description`, `button_text`, and `card` are unchanged. An invalid email still shows the error on the field. A duplicate address still shows the same dialog and still stores one row.

The engine adds its importmap before the host map, the same way Flatpack does. That pin loads the controller that opens the dialog. A second copy of the pin in the host `config/importmap.rb` replaces it. Delete a copied signup template so the dialog can render.

### 1.2.0

Hosts already on 1.1.0:

1. Point `recording_studio_early_access` at GitHub tag `v1.2.0`.
2. Set any `landing_*` options you want in `config/initializers/recording_studio_early_access.rb`. The page works with the defaults if you skip this.
3. Open the engine root, or add `root to: "recording_studio_early_access/landing#show"` when the page should be the site root. Keep the engine mounted so the form can post.
4. Rebuild Tailwind with `bin/rails tailwindcss:build`.

`Signup::Component` arguments are unchanged. `heading: nil`, `description: nil`, and `card: false` still hide those parts.

### 1.1.0

Hosts already on 1.0.0:

1. Point `flat_pack` at GitHub tag `v0.3.4`. The gemspec now requires `flat_pack >= 0.3.4`.
2. Rebuild Tailwind with `bin/rails tailwindcss:build`. The pill classes are `rounded-[var(--form-control-round-radius)]` on the email field and `rounded-[var(--button-round-border-radius)]` on the button. `--form-control-round-radius` is in `flat_pack/variables`. Do not rerun `flat_pack:install` unless the host copied that stylesheet by hand.
3. Delete a copied `flat_pack/heroicons` importmap pin. Flatpack 0.2.0 removed that file and draws icons on the server.
4. Delete copied TipTap pins, or match the current Flatpack engine importmap (`?deps=` and `preload: false`). This file is drawn after the engine, so a stale copy replaces the engine pins.

The form arguments are the same. The email field and the button render as pills.

### 1.0.0

1.0.0 is the first release of this gem. Hosts that were using the addon template should replace that gem, then:

1. Add `recording_studio_admin` v2.19.1 and `recording_studio_logs` v0.8.2.
2. Run `bin/rails generate recording_studio_early_access:migrations` and migrate. That creates `recording_studio_early_access_registrations` with a unique index on `email`.
3. Mount this engine and Recording Studio Admin, add the `AdminRoot` recordable, and grant staff on its root recording.
4. Set `config.enabled` and render `RecordingStudioEarlyAccess::Signup::Component` on the public page.
5. Rebuild Tailwind after adding the `@source` lines above.
