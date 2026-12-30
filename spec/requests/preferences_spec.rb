require 'rails_helper'

describe 'User preferences', type: :request do
  let(:user) do
    create :user,
           nickname:    'akira',
           uid:         1234,
           provider:    'github',
           gravatar_id: 'abc123',
           token:       'secret-token'
  end

  before do
    mock_is_admin
    login user
  end

  describe 'PATCH /preferences/update' do
    it 'updates the settings exposed by the preferences form' do
      page.driver.submit :patch, update_preferences_path, {
        user: {
          email_frequency:              'weekly',
          time_zone:                    'UTC',
          ignored_organisations_string: 'foo, bar'
        }
      }

      user.reload
      expect(user.email_frequency).to eq('weekly')
      expect(user.time_zone).to eq('UTC')
      expect(user.ignored_organisations).to eq(%w[foo bar])
    end

    it 'does not change identity attributes supplied by the client' do
      page.driver.submit :patch, update_preferences_path, {
        user: {
          uid:         '999',
          provider:    'attacker',
          nickname:    'evil',
          gravatar_id: 'evil',
          token:       'stolen'
        }
      }

      user.reload
      expect(user.uid).to eq(1234)
      expect(user.provider).to eq('github')
      expect(user.nickname).to eq('akira')
      expect(user.gravatar_id).to eq('abc123')
      expect(user.token).to eq('secret-token')
    end

    it 'does not allow a nickname payload to reach the profile page' do
      payload = 'x" onload="alert(document.domain)" a="'

      page.driver.submit :patch, update_preferences_path, { user: { nickname: payload } }

      expect(user.reload.nickname).to eq('akira')
      visit user_path(user)
      expect(page.body).not_to include('onload="alert')
    end
  end

  describe 'public profile' do
    it 'links to the GitHub profile for the stored nickname' do
      visit user_path(user)

      expect(page).to have_link 'github.com/akira', href: 'https://github.com/akira'
    end
  end
end
