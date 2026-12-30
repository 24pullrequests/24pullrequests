require 'rails_helper'

describe 'Pull request totals', type: :request do
  before do
    create_list :contribution, 30, body: 'happy 24 pull requests!'
  end

  it 'returns the count and page count as JSON' do
    get '/pull_requests/meta.json'

    expect(response.status).to eq 200
    expect(JSON.parse(response.body)).to eq('count' => 30, 'total_pages' => 2)
  end

  it 'renders the first page as HTML' do
    get '/pull_requests/meta'

    expect(response.status).to eq 200
    expect(response.body.scan('class="contribution').size).to eq 25
  end
end
