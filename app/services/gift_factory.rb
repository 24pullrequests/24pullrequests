class GiftFactory
  attr_reader :gift

  def self.create!(user, factory, attrs = {})
    gift_factory = GiftFactory.new(user, factory)
    gift_factory.create_from_attrs(attrs)
  end

  def initialize(user, factory)
    @user = user
    @factory = factory
  end

  def create_from_attrs(attrs = {})
    gift = @factory.call(attrs)
    gift.date = default_gift_date(gift.contribution) if attrs[:date].blank?
    gift.user = @user
    gift
  end

  private

  # Gift a contribution on the day it was opened when that day is free,
  # otherwise on the earliest free day.
  def default_gift_date(contribution)
    opened_on = contribution&.created_at&.to_date
    return opened_on if opened_on && @user.ungifted_dates.include?(opened_on)

    earliest_free_gift_date
  end

  def earliest_free_gift_date
    @user.ungifted_dates.first || Contribution::EARLIEST_PULL_DATE
  end
end
