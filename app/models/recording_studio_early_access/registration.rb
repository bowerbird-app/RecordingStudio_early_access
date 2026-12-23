# frozen_string_literal: true

require "csv"

module RecordingStudioEarlyAccess
  class Registration < ApplicationRecord
    normalizes :email, with: ->(email) { email.to_s.strip.downcase }

    validates :email, presence: { message: "Enter an email address." }
    validates :email,
              format: { with: URI::MailTo::EMAIL_REGEXP, message: "Enter a valid email address." },
              uniqueness: true,
              if: -> { email.present? }

    Result = Struct.new(:status, :registration, :error, keyword_init: true) do
      def accepted?
        %i[created duplicate].include?(status)
      end
    end

    def self.register(email)
      registration = new(email: email)
      return invalid_result(registration) unless registration.valid?

      registration.save!
      notify_created!(registration)
      Result.new(status: :created, registration: registration, error: nil)
    rescue ActiveRecord::RecordNotUnique
      Result.new(status: :duplicate, registration: nil, error: nil)
    end

    def self.matching(relation, query)
      term = query.to_s.strip.downcase
      return relation if term.blank?

      escaped = sanitize_sql_like(term)
      relation.where(arel_table[:email].matches("%#{escaped}%"))
    end

    def self.to_csv(relation = all)
      CSV.generate do |csv|
        csv << %w[Email Registered]
        relation.order(created_at: :desc).each do |registration|
          csv << [registration.email, registration.created_at.iso8601]
        end
      end
    end

    def self.invalid_result(registration)
      if registration.errors.of_kind?(:email, :taken)
        return Result.new(status: :duplicate, registration: nil, error: nil)
      end

      Result.new(status: :invalid, registration: registration, error: registration.errors[:email].first)
    end

    def self.notify_created!(registration)
      ActiveRecord.after_all_transactions_commit do
        SignupNotifications.notify!(registration)
      end
    end
    private_class_method :invalid_result, :notify_created!
  end
end
