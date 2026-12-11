# frozen_string_literal: true

require "test_helper"

class EarlyAccessConcurrencyTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  test "concurrent registrations store one normalised row" do
    email = "race-#{SecureRandom.hex(4)}@example.com"
    barrier = Queue.new
    errors = []
    mutex = Mutex.new

    threads = Array.new(2) do
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          barrier.pop
          RecordingStudioEarlyAccess::Registration.register("  #{email.upcase} ")
        end
      rescue StandardError => error
        mutex.synchronize { errors << error }
      end
    end

    2.times { barrier << true }
    threads.each(&:join)

    assert_empty errors
    assert_equal 1, RecordingStudioEarlyAccess::Registration.where(email: email).count
  ensure
    RecordingStudioEarlyAccess::Registration.where(email: email).delete_all if email
  end
end
