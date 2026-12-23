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

    # Determine the gift date:
    # 1. If a date was passed in explicitly (from the gift form; GiftsController#create passed it before, but the factory overwrote it), use it
    # 2. Otherwise, use the day the contribution was opened, if that day is free
    # 3. Otherwise, fall back to the earliest free day, as before
    if attrs.key?(:date)
      gift.date = attrs[:date]
    elsif gift.contribution && @user.ungifted_dates.include?(gift.contribution.created_at.to_date)
      gift.date = gift.contribution.created_at.to_date
    else
      gift.date = earliest_free_gift_date
    end

    gift.user = @user
    gift
  end

  private

  def earliest_free_gift_date
    # Query Gift directly to avoid stale association records
    giftable_dates = Gift.giftable_dates
    taken_dates = Gift.where(user: @user).pluck(:date)
    (giftable_dates - taken_dates).first || Contribution::EARLIEST_PULL_DATE
  end
end
