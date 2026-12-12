# frozen_string_literal: true

RecordingStudioEarlyAccess::Engine.routes.draw do
  root to: "landing#show"
  get "/", to: "landing#show", as: :landing
  get "export", to: "registrations#export", as: :export_registrations
  resources :registrations, only: %i[create destroy]
end
