class Event < ApplicationRecord
  belongs_to :user
  validates :name, :location, :url, :start_time, :description, presence: true
  validates :url, format: URI::Parser.new.make_regexp(%w(http https))
  validate :validate_start_time_is_in_range, if: :start_time
  validate :validate_start_time_is_not_in_the_past, if: :start_time

  # Use the locale's own event format, then its rails-i18n long format.
  # Locales rails-i18n names differently (pt_br, zh_Hans, zh_Hant) have
  # neither, so they keep the English pattern.
  def formatted_date
    if I18n.exists?('time.formats.event', locale: I18n.locale, fallback: false)
      I18n.l(start_time, format: :event).squish
    elsif I18n.exists?('time.formats.long', locale: I18n.locale, fallback: false)
      I18n.l(start_time, format: :long).squish
    else
      start_time.strftime('%A %d %B %Y at %I:%M%p')
    end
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
