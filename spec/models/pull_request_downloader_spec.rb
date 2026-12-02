require 'rails_helper'

describe PullRequestDownloader, type: :model do
  it 'fetches details only for public PRs opened during the campaign and skips missing PRs' do
    date = Contribution::EARLIEST_PULL_DATE
    event = {
      type: 'PullRequestEvent', public: true, created_at: date.iso8601, repo: { name: 'example/project' },
      payload: { action: 'opened', number: 1 }
    }
    events = [
      event.merge(public: false),
      event.merge(type: 'IssuesEvent'),
      event.merge(payload: { action: 'reopened', number: 1 }),
      event.merge(created_at: (date - 1.day).iso8601),
      event.merge(payload: { action: 'opened', number: 2 }),
      event
    ]
    headers = { 'Content-Type' => 'application/json' }
    stub_request(:get, 'https://api.github.com/users/foobar/events?per_page=100').
      to_return(body: events.to_json, headers: headers)
    stub_request(:get, 'https://api.github.com/repos/example/project/pulls/2').to_return(status: 404)
    details = stub_request(:get, 'https://api.github.com/repos/example/project/pulls/1').
      to_return(body: { number: 1, base: { repo: { private: false } } }.to_json, headers: headers)

    expect(described_class.new('foobar', 'token').pull_requests.collect(&:number).to_a).to eq([1])
    expect(details).to have_been_requested.once
  end
end
