# frozen_string_literal: true

RecordingStudioEarlyAccess::Engine.routes.draw do
  get "export", to: "registrations#export", as: :export_registrations
  resources :registrations, only: %i[create destroy]
end
