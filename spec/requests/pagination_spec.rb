require 'rails_helper'

describe 'Pagination parameters', type: :request do
  %w[html json].each do |format|
    ['page%5Bsize%5D=5', 'page%5B%5D=5', 'page%5B%5D%5Bsize%5D=5'].each do |query|
      it "rejects #{query} for #{format} requests" do
        get "/projects.#{format}?#{query}"

        expect(response).to have_http_status(:bad_request)
      end
    end

    ['', '?page=1', '?page=100'].each do |query|
      it "accepts /projects.#{format}#{query}" do
        get "/projects.#{format}#{query}"

        expect(response).to have_http_status(:ok)
      end
    end
  end

  it 'keeps the JSON page limit' do
    get '/projects.json?page=101'

    expect(response).to have_http_status(:forbidden)
    expect(JSON.parse(response.body)).to eq([])
  end

  it 'does not apply the JSON page limit to HTML requests' do
    get '/projects?page=101'

    expect(response).to have_http_status(:ok)
  end
end
