require 'rails_helper'

describe 'Synchronizing pull requests', type: :request do
  it 'imports a compact GitHub event and refreshes the same contribution on the next sync' do
    user = create(:user, email_frequency: 'daily')
    mock_is_admin
    login user
    allow(Rails.application.config).to receive(:pull_request_downloader).and_return(PullRequestDownloader.method(:new))

    repo = 'example/project'
    api_url = "https://api.github.com/repos/#{repo}/pulls/1"
    html_url = "https://github.com/#{repo}/pull/1"
    opened_at = Time.utc(Tfpullrequests::Application.current_year, 12, 1, 7)
    event = {
      type: 'PullRequestEvent', public: true, created_at: (opened_at + 1.second).iso8601,
      repo: { name: repo }, payload: { action: 'opened', number: 1, pull_request: { number: 1, url: api_url } }
    }
    headers = { 'Content-Type' => 'application/json' }
    stub_request(:get, "https://api.github.com/users/#{user.nickname}/events?per_page=100").
      to_return(body: [event].to_json, headers: headers)

    details = {
      html_url: html_url, title: 'Fix parsing', body: 'Handle empty input.', created_at: opened_at.iso8601,
      state: 'open', merged: false, merged_by: nil, base: { repo: { full_name: repo, language: 'Ruby', private: false } }
    }
    stub_request(:get, api_url).to_return(
      { body: details.to_json, headers: headers },
      { body: details.merge(state: 'closed', merged: true, merged_by: { id: 123 }).to_json, headers: headers }
    )

    page.driver.post pull_request_download_path
    expect(page.driver.response.status).to eq(200)
    expect(page).to have_link('Fix parsing', href: html_url)
    contribution = user.contributions.sole
    expect(contribution).to have_attributes(created_at: opened_at, repo_name: repo, language: 'Ruby', state: 'open')

    page.driver.post pull_request_download_path
    expect(page.driver.response.status).to eq(200)
    expect(user.contributions.reload.sole).to have_attributes(id: contribution.id, created_at: opened_at,
                                                              state: 'closed', merged: true, merged_by_id: 123)
  end
end
