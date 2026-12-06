class Event < ApplicationRecord
  belongs_to :user
  validates :name, :location, :url, :start_time, :description, presence: true
  validates :url, format: URI::Parser.new.make_regexp(%w(http https))
  validate :validate_start_time_is_in_range, if: :start_time
  validate :validate_start_time_is_not_in_the_past, if: :start_time

  def formatted_date
    # Locales without their own event format use their long format,
    # so they don't inherit the English "at 03:30PM" pattern
    format = I18n.exists?('time.formats.event', locale: I18n.locale, fallback: false) ? :event : :long
    I18n.l(start_time, format: format)
  end

  def can_edit?(user)
    return false unless user.present?
    user_id == user.id || user.admin?
  end

  def validate_start_time_is_in_range
    errors.add(:start_time, :not_in_range) unless (Time.parse('1st December')..Time.parse('25th December')).cover?(start_time)
  end

  def validate_start_time_is_not_in_the_past
    errors.add(:start_time, :in_past) unless start_time >= Time.zone.now.beginning_of_day
  end
end
