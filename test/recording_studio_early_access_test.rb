# frozen_string_literal: true

require "test_helper"

class RecordingStudioEarlyAccessTest < Minitest::Test
  def test_version_matches_release
    assert_equal "1.10.0", ::RecordingStudioEarlyAccess::VERSION
  end

  def test_engine_exists
    assert_kind_of Class, ::RecordingStudioEarlyAccess::Engine
  end

  def test_gemspec_pins_recording_studio_7
    gemspec = File.read(File.expand_path("../recording_studio_early_access.gemspec", __dir__))

    assert_includes gemspec, 'spec.add_dependency "flat_pack", ">= 0.5.19"'
    assert_includes gemspec, 'spec.add_dependency "recording_studio_external_embed", ">= 0.6.0", "< 1.0"'
    assert_includes gemspec, 'spec.add_dependency "recording_studio", ">= 7.15.0", "< 8.0"'
    assert_includes gemspec, 'spec.add_dependency "recording_studio_admin", ">= 2.15.0", "< 3.0"'
    refute_includes gemspec, "recording_studio_notifications"
    refute_includes gemspec, '"~> 4.2"'
  end

  def test_gemspec_excludes_cursor_config
    spec = Gem::Specification.load(File.expand_path("../recording_studio_early_access.gemspec", __dir__))
    cursor_files = spec.files.select { |path| path == ".cursor" || path.split("/").include?(".cursor") }

    assert_empty cursor_files, "gemspec must not package .cursor/ (got #{cursor_files.inspect})"
    assert_includes spec.files, "app/assets/images/recording_studio_early_access/hero.jpg"
  end

  def test_cursor_environment_is_repo_managed_without_snapshot
    path = File.expand_path("../.cursor/environment.json", __dir__)
    json = JSON.parse(File.read(path))

    assert_equal "recording-studio-early-access", json["name"]
    assert_equal ".cursor/install.sh", json["install"]
    assert_equal ".cursor/start.sh", json["start"]
    refute json.key?("snapshot"), "snapshot pins a Personal build and skips install"
    refute json.key?("agentCanUpdateSnapshot")
  end

  def test_cursor_install_still_fetches_skills
    install_script = File.read(File.expand_path("../.cursor/install.sh", __dir__))

    assert_includes install_script, "fetch-skills.sh"
  end

  def test_gemfiles_pin_core_7_cohort
    root = File.read(File.expand_path("../Gemfile", __dir__))
    gemfile = File.read(File.expand_path("dummy/Gemfile", __dir__))

    assert_includes root, '"~> 0.5", github: "bowerbird-app/flatpack", tag: "v0.5.42"'
    assert_includes root, '"~> 0.10", github: "bowerbird-app/RecordingStudio_external_embed", tag: "v0.10.0"'
    assert_includes root, '"~> 7.17", github: "bowerbird-app/RecordingStudio", tag: "v7.17.0"'
    refute_includes root, 'tag: "v4.7.1"'

    assert_includes gemfile, '"~> 7.17", github: "bowerbird-app/RecordingStudio", tag: "v7.17.0"'
    refute_includes gemfile, 'tag: "v4.7.1"'
    refute_includes gemfile, 'tag: "v4.7.0"'
    assert_includes gemfile, '"~> 0.71", github: "bowerbird-app/RecordingStudio_accessible", tag: "v0.71.0"'
    refute_includes gemfile, 'tag: "v0.18.0"'
    assert_includes gemfile, '"~> 1.4", github: "bowerbird-app/RecordingStudio_trashable"'
    assert_includes gemfile, 'tag: "v1.4.0", require: false'
    refute_includes gemfile, 'tag: "v0.17.0"'
    assert_includes gemfile, '"~> 0.23", github: "bowerbird-app/RecordingStudio_root_switchable", tag: "v0.23.0"'
    refute_includes gemfile, 'tag: "v0.16.0"'
    assert_includes gemfile, '"~> 0.12", github: "bowerbird-app/RecordingStudio_metrics", tag: "v0.12.0"'
    refute_includes gemfile, 'tag: "v0.3.1"'
    assert_includes gemfile, '"~> 0.11", github: "bowerbird-app/RecordingStudio_cache", tag: "v0.11.0"'
    refute_includes gemfile, 'tag: "v0.5.0"'
    assert_includes gemfile, '"~> 2.35", github: "bowerbird-app/RecordingStudio_admin", tag: "v2.35.0"'
    assert_includes gemfile, '"~> 0.13", github: "bowerbird-app/RecordingStudio_orderable", tag: "v0.13.0"'
    assert_includes gemfile, '"~> 0.10", github: "bowerbird-app/RecordingStudio_logs", tag: "v0.10.0"'
    assert_includes root, '"~> 2.35", github: "bowerbird-app/RecordingStudio_admin", tag: "v2.35.0"'
    assert_includes root, '"~> 0.13", github: "bowerbird-app/RecordingStudio_orderable", tag: "v0.13.0"'
    assert_includes root, '"~> 0.10", github: "bowerbird-app/RecordingStudio_logs", tag: "v0.10.0"'
    assert_includes gemfile, '"~> 0.5", github: "bowerbird-app/flatpack", tag: "v0.5.42"'
    assert_includes gemfile, '"~> 0.10", github: "bowerbird-app/RecordingStudio_external_embed", tag: "v0.10.0"'
    refute_includes gemfile, 'tag: "v0.1.331"'
    refute_includes gemfile, "recording_studio/v3.0.0"
    refute_includes gemfile, "allow_unauthorized_writes"
  end

  def test_dummy_schema_includes_accessible_depends_on_recording_id
    schema = File.read(File.expand_path("dummy/db/schema.rb", __dir__))
    migration = File.read(
      File.expand_path(
        "dummy/db/migrate/20260911024811_add_depends_on_recording_id_to_recording_studio_accesses.rb",
        __dir__
      )
    )

    assert_includes schema, 't.uuid "depends_on_recording_id"'
    assert_includes schema, "index_recording_studio_accesses_on_depends_on_recording_id"
    assert_includes migration, "add_column :recording_studio_accesses, :depends_on_recording_id, :uuid"
    assert_includes schema, 'create_table "recording_studio_access_invitations"'
    assert_includes schema, "idx_rs_access_invitations_token_digest"
    invitation_migration = File.read(
      File.expand_path(
        "dummy/db/migrate/20261001000011_create_recording_studio_access_invitations.rb",
        __dir__
      )
    )
    assert_includes invitation_migration, "create_table :recording_studio_access_invitations"
    assert_includes schema, 't.string "role", default: "view", null: false'
    refute_includes schema, 't.integer "role", default: 0, null: false'
    role_migration = Dir.glob(
      File.expand_path("dummy/db/migrate/*_change_recording_studio_accesses_role_to_string.rb", __dir__)
    ).max
    assert role_migration, "expected role-column migration in dummy db/migrate"
    assert_includes File.read(role_migration), "change_column :recording_studio_accesses, :role, :string"

    assert_includes schema, 'create_table "recording_studio_access_constraints"'
    assert_includes schema, 'create_table "recording_studio_access_rules"'
    assert_includes schema, "index_recording_studio_access_constraints_on_action"
    assert_includes schema, "index_recording_studio_access_rules_on_action"
    constraint_migration = Dir.glob(
      File.expand_path("dummy/db/migrate/*_create_recording_studio_access_constraints.rb", __dir__)
    ).max
    rule_migration = Dir.glob(
      File.expand_path("dummy/db/migrate/*_create_recording_studio_access_rules.rb", __dir__)
    ).max
    assert constraint_migration, "expected access constraints migration in dummy db/migrate"
    assert rule_migration, "expected access rules migration in dummy db/migrate"
    assert_includes File.read(constraint_migration), "create_table :recording_studio_access_constraints"
    assert_includes File.read(rule_migration), "create_table :recording_studio_access_rules"

    events_table = schema[/create_table "recording_studio_events".*?^  end/m]
    assert_includes events_table, 't.uuid "root_recording_id", null: false'
    events_migration = Dir.glob(
      File.expand_path("dummy/db/migrate/*_add_root_recording_id_to_recording_studio_events.rb", __dir__)
    ).max
    assert events_migration, "expected events root_recording_id migration in dummy db/migrate"
    assert_includes File.read(events_migration), "add_column :recording_studio_events, :root_recording_id"
    assert_includes schema, 'create_table "recording_studio_access_requests"'
    assert_includes schema, 't.boolean "trash_root"'
  end

  def test_template_does_not_ship_copied_core_hooks_or_base_service
    refute File.exist?(File.expand_path("../lib/recording_studio_early_access/hooks.rb", __dir__))
    refute File.exist?(File.expand_path("../lib/recording_studio_early_access/services/base_service.rb", __dir__))
    refute File.exist?(File.expand_path("../lib/recording_studio_early_access/services/example_service.rb", __dir__))
  end

  def test_example_capability_is_not_shipped
    example_path = File.expand_path("../lib/recording_studio_early_access/capabilities/example.rb", __dir__)
    refute File.exist?(example_path)
    library = File.read(File.expand_path("../lib/recording_studio_early_access.rb", __dir__))
    refute_includes library, "capabilities/example"
  end

  def test_dummy_app_uses_recording_studio_default_layout
    application_controller_path = File.expand_path("dummy/app/controllers/application_controller.rb", __dir__)
    controller_source = File.read(application_controller_path)

    assert_includes controller_source, "recording_studio_layout { devise_controller? ? \"application\" : nil }"
    refute_includes controller_source, "UsesDefaultLayout"
    refute_includes controller_source, "action_layout"
    refute_includes controller_source, "flat_pack_sidebar"
    refute File.exist?(File.expand_path("dummy/app/views/layouts/flat_pack_sidebar.html.erb", __dir__))
    refute File.exist?(File.expand_path("dummy/app/views/layouts/flat_pack/_sidebar.html.erb", __dir__))
  end

  def test_dummy_login_layout_keeps_flatpack_assets_without_tight_main_offset
    application_layout = File.read(File.expand_path("dummy/app/views/layouts/application.html.erb", __dir__))

    assert_includes application_layout, '<html data-theme="rounded">'
    assert_includes application_layout, 'stylesheet_link_tag "flat_pack/variables"'
    assert_includes application_layout, 'stylesheet_link_tag "flat_pack/application"'
    assert_includes application_layout, 'stylesheet_link_tag "flat_pack/rich_text"'
    assert_includes application_layout, "javascript_importmap_tags"
    assert_includes application_layout, "min-h-screen"
    refute_includes application_layout, "mt-28"
    refute_includes application_layout, "flat_pack_sidebar"
  end

  def test_dummy_tailwind_keeps_flatpack_theme_selection_in_flatpack
    tailwind_source = File.read(File.expand_path("dummy/app/assets/tailwind/application.css", __dir__))

    assert_includes tailwind_source, "../../../vendor/engines/flat_pack/app/components"
    assert_includes tailwind_source, "../../../vendor/engines/recording_studio/app/views"
    refute_includes tailwind_source, "vendor/bundle/**/flatpack/app/components"
    refute_includes tailwind_source, "recordingstudio-*"
    refute_includes tailwind_source, "@theme"
    refute_includes tailwind_source, ":root {"
    refute_includes tailwind_source, "--color-fp-primary"

    head_partial = File.read(
      File.expand_path("dummy/app/views/recording_studio/_default_layout_head.html.erb", __dir__)
    )
    assert_includes head_partial, 'stylesheet_link_tag "flat_pack/application"'

    rake_task = File.read(File.expand_path("dummy/lib/tasks/tailwindcss.rake", __dir__))
    assert_includes rake_task, "FlatPack::Engine.root"
    assert_includes rake_task, "RecordingStudio::Engine.root"
    assert_includes rake_task, "RecordingStudioAdmin::Engine.root"
    assert_includes rake_task, "RecordingStudioEarlyAccess::Engine.root"
    assert_includes rake_task, "tailwindcss:link_engine_sources"
  end

  def test_recording_studio_keeps_strict_recordable_declarations_enabled
    initializer_path = File.expand_path("dummy/config/initializers/recording_studio.rb", __dir__)
    initializer_source = File.read(initializer_path)

    assert_includes initializer_source, "config.require_recordable_declarations = true"
    expected_types = 'config.recordable_types = [ "AdminRoot", "Workspace", "Folder", "Page" ]'
    assert_includes initializer_source, expected_types
    refute_includes initializer_source, "config.include_children"
    refute_includes initializer_source, "config.features."
    refute_includes initializer_source, "v3"
  end

  def test_dummy_readme_explains_dummy_app_purpose
    readme_path = File.expand_path("dummy/README.md", __dir__)
    readme_source = File.read(readme_path)

    assert_includes readme_source, "This Rails app exists to validate early access in a real host application"
    assert_includes readme_source, "/recording_studio"
    assert_includes readme_source, "redirects to `/`"
    refute_includes readme_source, "flat_pack_sidebar"
  end

  def test_product_readme_explains_early_access
    readme = File.read(File.expand_path("../README.md", __dir__))

    assert_includes readme, "RecordingStudioEarlyAccess.enabled?"
    assert_includes readme, "Signup::Component"
    assert_includes readme, "create_root_recording!"
    assert_includes readme, "v7.17.0"
    assert_includes readme, "v0.5.42"
    assert_includes readme, "flat_pack >= 0.5.19"
    assert_includes readme, "size: :lg"
    assert_includes readme, "recording_studio_external_embed"
    assert_includes readme, "v0.10.0"
    assert_includes readme, "landing_video_url"
    assert_includes readme, "landing_mobile_video_url"
    assert_includes readme, "v1.10.0"
    assert_includes readme, "v1.9.0"
    assert_includes readme, "v1.8.0"
    assert_includes readme, "recording_studio_notifications"
    assert_includes readme, "early_access_signup"
    assert_includes readme, "rollup_delivery_enabled"
    assert_includes readme, "recording_studio_notifications:deliver_rollups"
    assert_includes readme, "landing_footer_links"
    assert_includes readme, "landing_seo_title"
    assert_includes readme, "--form-control-round-radius"
    assert_includes readme, "v2.19.1"
    assert_includes readme, "v2.35.0"
    assert_includes readme, "v0.10.0"
    assert_includes readme, "bin/rails generate flat_pack:install"
    assert_includes readme, "Get early access"
    assert_includes readme, "card: false"
    refute_includes readme, "UsesDefaultLayout"
    refute_includes readme, "v3 declarations"
    refute_includes readme, "RecordingStudio v3"
    refute_includes readme, "ExampleService"
    refute_includes readme, "recording_studio/v3.0.0"
  end

  def test_dummy_drops_removed_card_style_and_view_component_advisory
    home = File.read(File.expand_path("dummy/app/views/home/index.html.erb", __dir__))
    login = File.read(File.expand_path("dummy/app/views/devise/sessions/new.html.erb", __dir__))
    audit = File.read(File.expand_path("dummy/config/bundler-audit.yml", __dir__))
    readme = File.read(File.expand_path("../README.md", __dir__))

    refute_match(/FlatPack::Card::Component\.new\([^)]*style:/, home)
    refute_match(/FlatPack::Card::Component\.new\([^)]*style:/, login)
    refute_includes audit, "GHSA-8qw7-6phv-7q6p"
    refute_includes readme, "flatpack/app/components"
    assert_includes readme, "bin/rails generate flat_pack:install"
    assert_includes readme, '@source "../../vendor/bundle/**/recording_studio_early_access/app/views/**/*.erb";'

    importmap = File.read(File.expand_path("dummy/config/importmap.rb", __dir__))
    stimulus_loader = File.read(File.expand_path("dummy/app/javascript/controllers/index.js", __dir__))
    refute_includes importmap, "recording_studio_root_switchable"
    refute_match(%r{^\s*pin\s+["']flat_pack/heroicons["']}, importmap)
    assert_includes importmap, "controllers/recording_studio_admin"
    refute_includes stimulus_loader, "recording_studio_root_switchable"
    copied_root_switch = File.expand_path(
      "dummy/app/views/recording_studio_root_switchable/root_switches/show.html.erb",
      __dir__
    )
    refute File.exist?(copied_root_switch)
  end

  def test_dummy_root_switch_dropdown_uses_the_public_helper
    helper = File.read(File.expand_path("dummy/app/helpers/application_helper.rb", __dir__))

    assert_includes helper, "recording_studio_root_switch_dropdown"
    assert_includes helper, "flat_pack_page_nav"
    assert_includes helper, "recording_studio_page_nav_right"
    refute_includes helper, "RowsComponent"
    refute_includes helper, "temporary shim"
    refute_includes helper, "recording_studio_page_nav("
    refute_includes helper, "class_eval"
    refute_includes helper, "prepend"
  end

  def test_dummy_home_page_renders_the_signup_component
    view_source = File.read(File.expand_path("dummy/app/views/home/index.html.erb", __dir__))

    assert_includes view_source, "RecordingStudioEarlyAccess::Signup::Component"
    assert_includes view_source, "dummy_page_nav"
    refute_includes view_source, "FlatPack::Breadcrumb::Component"

    bare = File.read(File.expand_path("dummy/app/views/home/bare.html.erb", __dir__))
    routes = File.read(File.expand_path("dummy/config/routes.rb", __dir__))

    assert_includes bare, "heading: nil"
    assert_includes bare, "description: nil"
    assert_includes bare, "card: false"
    assert_includes routes, 'get "bare"'
  end

  def test_dummy_does_not_ship_template_docs
    refute File.exist?(File.expand_path("dummy/app/controllers/docs_controller.rb", __dir__))
    assert_empty Dir[File.expand_path("dummy/app/views/docs/**/*.html.erb", __dir__)]
  end

  def test_engine_does_not_ship_a_home_view
    view_path = File.expand_path("../app/views/recording_studio_early_access/home/index.html.erb", __dir__)

    refute File.exist?(view_path)
  end
end
