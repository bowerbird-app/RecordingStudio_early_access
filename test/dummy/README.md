# Dummy App

This Rails app exists to validate early access in a real host application.

## What It Covers

- A public home page with the early access form
- Devise authentication with a seeded admin user
- `Current.actor` wiring for Recording Studio events
- An admin root plus seeded workspace, folder, and page recordables
- Recording Studio Admin at `/admin`, including the Early access section
- Optional admin signup notices. Dummy does not load Notifications. Tests stub that API.
- Recording Studio default layout, FlatPack assets, and Tailwind source scanning
- Mounted `RecordingStudio::Engine` route behavior inside a host app

## Quick Start

```bash
cd test/dummy
bundle install
bin/rails db:setup
bin/dev
```

Run the commands above from the dummy app directory, not the repository root.

The home page is public. Open `/admin` and sign in with:

- Email: `admin@admin.com`
- Password: `Password`

## Useful Routes

- `/` renders the early access form
- `/bare` renders the same form with no heading, description, or card
- `/recording_studio_early_access` is the public landing page. A valid email opens the success dialog on this page and on the embedded form. The footer shows Help, Press Center, Privacy Statement, and Terms & Conditions.
- `/help` and `/press` are the dummy footer pages.
- `/admin` opens Recording Studio Admin
- `/recording_studio` redirects to `/`
- `/users/sign_in` is the staff sign-in page
