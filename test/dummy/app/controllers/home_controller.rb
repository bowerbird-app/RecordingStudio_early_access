class HomeController < ApplicationController
  skip_before_action :authenticate_user!
  layout :home_layout

  def index
  end

  def bare
    render layout: "application"
  end

  private

  def home_layout
    return recording_studio_resolved_layout if current_user

    "application"
  end
end
