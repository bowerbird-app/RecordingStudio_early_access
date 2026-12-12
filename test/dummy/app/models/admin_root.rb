# frozen_string_literal: true

class AdminRoot < ApplicationRecord
  recording_studio_recordable label: "Admin", root: true
  include RecordingStudioAdmin::AllowsAdminSections
  RecordingStudio.enable_capability(:accessible, on: self) if defined?(RecordingStudioAccessible)

  recording_studio_admin_sections { section :early_access }
end
