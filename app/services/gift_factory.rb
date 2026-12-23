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

    contribution_day = gift.contribution&.created_at&.to_date

    if attrs.key?(:date)
      gift.date = attrs[:date]
    elsif @user.ungifted_dates.include?(contribution_day)
      gift.date = contribution_day
    else
      gift.date = earliest_free_gift_date
    end

    gift.user = @user
    gift
  end

  private

  def earliest_free_gift_date
    @user.ungifted_dates.first || Contribution::EARLIEST_PULL_DATE
  end
end
