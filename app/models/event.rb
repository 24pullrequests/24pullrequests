class Event < ApplicationRecord
  belongs_to :user
  normalizes :url, with: ->(url) { url.strip }
  validates :name, :location, :url, :start_time, :description, presence: true
  validates :url, format: /\Ahttps?:\/\/\S+\z/i
  validate :validate_start_time_is_in_range, if: :start_time
  validate :validate_start_time_is_not_in_the_past, if: :start_time

  # pt_br, zh_Hans and zh_Hant have no rails-i18n formats and keep the English pattern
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
