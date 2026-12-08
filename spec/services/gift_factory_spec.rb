require 'rails_helper'

describe GiftFactory do
  let(:user) { FactoryBot.create(:user) }
  let(:contribution) { FactoryBot.create(:contribution) }
  let(:gift_factory) { Gift.public_method(:new) }

  describe "#create!" do
    it "generates a new gift for the user" do
      gift = GiftFactory.create!(user, gift_factory, contribution_id: contribution.id)
      expect(gift.contribution).to eq(contribution)
    end
  end

  describe '#create_from_attrs' do
    it 'creates a new present' do
      factory = GiftFactory.new(user, gift_factory)
      gift = factory.create_from_attrs({})

      expect(gift.date).to eq(Contribution::EARLIEST_PULL_DATE)
    end
  end

  describe '#create_from_attrs with a contribution' do
    let(:year) { Tfpullrequests::Application.current_year }
    let(:opened_on) { Date.new(year, 12, 22) }
    let(:contribution) { FactoryBot.create(:contribution, user: user, created_at: Time.utc(year, 12, 22, 12)) }

    it 'gifts the contribution on the day it was opened' do
      gift = GiftFactory.create!(user, gift_factory, contribution: contribution)

      expect(gift.date).to eq(opened_on)
    end

    it 'falls back to the earliest free date when that day is already gifted' do
      other = FactoryBot.create(:contribution, user: user, created_at: Time.utc(year, 12, 22, 9))
      user.gifts.create!(contribution: other, date: opened_on)

      gift = GiftFactory.create!(user, gift_factory, contribution: contribution)

      expect(gift.date).to eq(Date.new(year, 12, 1))
    end

    it 'keeps a date chosen by the user' do
      chosen = Date.new(year, 12, 3)

      gift = GiftFactory.create!(user, gift_factory, contribution: contribution, date: chosen)

      expect(gift.date).to eq(chosen)
    end

    it 'keeps a date chosen in the gift form' do
      params = ActionController::Parameters.new(date: "#{year}-12-03").permit(:date).merge(contribution: contribution)

      gift = GiftFactory.create!(user, gift_factory, params)

      expect(gift.date).to eq(Date.new(year, 12, 3))
    end
  end

  context "when the user has gifted some PRs" do
    describe "#create_from_attrs" do
      before do
        user.gifts.create!({
          user: user,
          contribution: contribution,
          date: Date.new(Tfpullrequests::Application.current_year, 12, 5)
        })
      end

      it "creates a new present" do
        factory = GiftFactory.new(user, gift_factory)
        gift = factory.create_from_attrs({})

        expect(gift.date).to eq(Contribution::EARLIEST_PULL_DATE)
      end
    end
  end
end
