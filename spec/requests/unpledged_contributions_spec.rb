require 'rails_helper'

describe 'Contributions from users who have not pledged', type: :request do
  subject { page }

  let(:pledged_user) { create :user }
  let(:unpledged_user) { create :user, pledged_at: nil }
  let(:project) { create :project, github_url: 'https://github.com/octocat/hello' }

  before do
    create :contribution, user: pledged_user, title: 'Visible change', repo_name: 'octocat/hello', language: 'Ruby'
    create :contribution, user: unpledged_user, title: 'Hidden change', repo_name: 'octocat/hello', language: 'Ruby'
  end

  shared_examples 'a page that hides them' do
    it { is_expected.to have_content 'Visible change' }
    it { is_expected.not_to have_content 'Hidden change' }
  end

  describe 'the homepage' do
    before { visit root_path }

    it_behaves_like 'a page that hides them'
    it { is_expected.to have_content 'Latest Contributions (1 total)' }
  end

  describe 'the contributions list' do
    before { visit pull_requests_path }

    it_behaves_like 'a page that hides them'
    it { is_expected.to have_content '1 contributions already made!' }
  end

  describe 'the language contributions list' do
    before { visit pull_requests_language_path('ruby') }

    it_behaves_like 'a page that hides them'
  end

  describe 'the project page' do
    before { visit project_path(project) }

    it_behaves_like 'a page that hides them'
    it { is_expected.not_to have_content unpledged_user.nickname }
  end

  describe 'the contribution page' do
    it 'is not found' do
      visit contribution_path(unpledged_user.contributions.first)

      expect(page.status_code).to eq 404
    end
  end

  describe 'the user list' do
    before { visit users_path }

    it 'counts no contributions for the unpledged user' do
      is_expected.to have_css '.avatar-cell', text: /#{unpledged_user.nickname}\s+0/
      is_expected.to have_css '.avatar-cell', text: /#{pledged_user.nickname}\s+1/
    end
  end

  describe 'the mergers list' do
    before { visit mergers_path }

    it 'lists only users who merged a visible contribution' do
      is_expected.to have_css '.username', text: pledged_user.nickname
      is_expected.not_to have_css '.username', text: unpledged_user.nickname
    end
  end

  describe 'the organisation page' do
    before do
      create :organisation, login: 'octo-org', users: [pledged_user, unpledged_user]
      visit organisation_path('octo-org')
    end

    it_behaves_like 'a page that hides them'
  end

  describe 'gifts on profiles' do
    before do
      create :gift, user: pledged_user, contribution: pledged_user.contributions.first
      create :gift, user: unpledged_user, contribution: unpledged_user.contributions.first
    end

    it 'shows the calendar for a pledged user' do
      visit user_path(pledged_user)

      is_expected.to have_css '.calendar-day.gifted', text: 'Visible change'
    end

    it 'shows no calendar for an unpledged user' do
      visit user_path(unpledged_user)

      is_expected.not_to have_css '.calendar-day'
      is_expected.not_to have_content 'Hidden change'
    end
  end

  describe 'their profile' do
    before { visit user_path(unpledged_user) }

    it { is_expected.not_to have_content 'Hidden change' }
  end

  describe 'their profile as JSON' do
    it 'lists no pull requests' do
      visit user_path(unpledged_user, format: :json)

      expect(JSON.parse(page.body)['pull_requests']).to be_empty
    end
  end

  describe 'after they pledge' do
    let!(:organisation) { create :organisation, users: [pledged_user, unpledged_user] }

    before do
      unpledged_user.pledge!
      visit pull_requests_path
    end

    it { is_expected.to have_content 'Hidden change' }

    it 'counts their contributions' do
      expect(unpledged_user.reload.contributions_count).to eq 1
    end

    it 'counts their contributions for their organisations' do
      expect(organisation.reload.contribution_count).to eq 2
    end
  end
end
