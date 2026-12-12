# Changelog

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
