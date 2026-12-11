# frozen_string_literal: true

class CreateRecordingStudioEarlyAccessRegistrations < ActiveRecord::Migration[8.1]
  def change
    create_table :recording_studio_early_access_registrations, id: :uuid do |t|
      t.string :email, null: false
      t.timestamps
    end

    add_index :recording_studio_early_access_registrations, :email, unique: true
  end
end
