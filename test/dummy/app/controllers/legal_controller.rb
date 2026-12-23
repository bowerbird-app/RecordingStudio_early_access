# frozen_string_literal: true

class LegalController < ApplicationController
  skip_before_action :authenticate_user!
  skip_recording_studio_root_resolution

  def privacy
  end

  def terms
  end

  def help
  end

  def press
  end
end
