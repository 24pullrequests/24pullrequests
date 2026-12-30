require 'rails_helper'

describe 'Content security policy', type: :request do
  before { visit root_path }

  it 'is sent in report-only mode' do
    expect(page.response_headers).to include('Content-Security-Policy-Report-Only')
    expect(page.response_headers).not_to include('Content-Security-Policy')
  end

  it 'allows the inline script through a nonce' do
    policy = page.response_headers['Content-Security-Policy-Report-Only']
    nonce = policy[/script-src [^;]*'nonce-([^']+)'/, 1]

    expect(nonce).to be_present
    expect(page).to have_css("script[nonce='#{nonce}']", visible: :all)
  end
end
