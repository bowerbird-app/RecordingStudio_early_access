# frozen_string_literal: true

module RecordingStudioEarlyAccess
  module Admin
    class EarlyAccessSection < RecordingStudioAdmin::Section
      key "early_access"
      icon :envelope
      title "Early access"
      subtitle "People who asked to try it first"
      blast_radius :site

      link :registrations,
           text: "View email addresses",
           url: ->(context) { context.admin_screen_path("early_access_registrations") },
           style: :primary

      link :download,
           text: "Download CSV",
           url: ->(_context) { RecordingStudioEarlyAccess.export_registrations_path },
           style: :secondary

      widget "widgets.early_access.count", view_variant: :compact, blast_radius: :site
    end

    class EarlyAccessScreen < RecordingStudioAdmin::Screen
      key "early_access_registrations"
      icon :envelope
      title "Early access"
      subtitle "Email addresses waiting for launch"
      blast_radius :site

      query { |_context| RecordingStudioEarlyAccess::Registration.order(created_at: :desc) }

      table do
        show_count
        filter :search, display_label: "Email address", apply: lambda { |relation, value, _context|
          RecordingStudioEarlyAccess::Registration.matching(relation, value)
        }
        column :email, title: "Email address"
        column :created_at, title: "Registered", value: lambda { |row, _context|
          row.created_at.in_time_zone.strftime("%-d %b %Y")
        }
        admin_action "early_access_registrations.remove"
      end
    end

    EarlyAccessCount = RecordingStudioAdmin::Widget.new("widgets.early_access.count", blast_radius: :site) do
      type :number
      title "People waiting"
      info "Email addresses collected for early access."
      hide_change
      hide_period
      value { |_context| RecordingStudioEarlyAccess::Registration.count }
      link_to { |context| context.admin_screen_path("early_access_registrations") }
      link_label "View email addresses"
    end

    class EarlyAccessResource < RecordingStudioAdmin::Resource
      key "early_access_registrations"
      section "early_access"
      blast_radius :site

      action :remove,
             text: "Remove",
             url: ->(record, _context) { RecordingStudioEarlyAccess.registration_path(record) },
             icon: :trash,
             method: :delete,
             confirm: "Remove this email address?",
             destructive: true,
             required_role: :admin,
             blast_radius: :site

      action :export,
             text: "Download CSV",
             url: ->(_record, _context) { RecordingStudioEarlyAccess.export_registrations_path },
             method: :get,
             required_role: :admin,
             blast_radius: :site
    end
  end
end
