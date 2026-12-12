# frozen_string_literal: true

module RecordingStudioEarlyAccess
  class LandingController < ApplicationController
    recording_studio_layout { RecordingStudio::DEFAULT_LAYOUT }

    skip_before_action :authenticate_user!, raise: false
    skip_before_action :resolve_recording_studio_root_switchable_current, raise: false

    def show
      @landing = Landing::Component.new
    end
  end
end
