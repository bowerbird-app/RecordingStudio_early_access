# frozen_string_literal: true

RecordingStudioAdmin.configure do |config|
  config.audit_log_model = nil
  config.default_mount_path = "/admin"
  config.access_recording_resolver = proc { RecordingStudioAccessible.admin_root }
  config.current_root_recording_resolver = proc { RecordingStudioAccessible.admin_root }
end
