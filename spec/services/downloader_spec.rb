require 'rails_helper'

describe Downloader do
  let(:user) { FactoryBot.create(:user) }
  let(:downloader) { Downloader.new(user) }

  describe '#get_organisations' do
    before do
      user_downloader = double(:user_downloader, user_organisations: [double_organisation])
      allow(downloader).to receive(:user_downloader).and_return(user_downloader)
    end

    it "creates a copy of all the user's organisations" do
      downloader.get_organisations

      expect(user.organisations.first.login).to eq('kobol')
    end
  end

  def double_organisation
    double(:organisation,
           id:    2,
           _rels: { avatar: double(:avatar, href: 'href') },
           login: 'kobol')
  end
end
