# Score facets for a GitHub repository, read from repos.ecosyste.ms.
# Returns nil when the request fails so the page can fall back to the stored score.
class RepoBreakdown
  API_URL = 'https://repos.ecosyste.ms'.freeze
  CACHE_TTL = 1.day
  FILES = %w[readme changelog contributing license code_of_conduct].freeze

  def initialize(repository)
    @repository = repository
  end

  def facets
    data = fetch
    return unless data.is_a?(Hash)

    files = data.dig('metadata', 'files') || {}
    {
      fork: data['fork'] == true,
      description: data['description'].present?,
      homepage: data['homepage'].present?,
      issues: data['has_issues'] == true
    }.merge(FILES.to_h { |file| [file.to_sym, files[file].present?] })
  end

  private

  def fetch
    Rails.cache.fetch("repo_breakdown/#{@repository.downcase}", expires_in: CACHE_TTL, skip_nil: true) do
      response = connection.get("/api/v1/hosts/GitHub/repositories/#{@repository}")
      JSON.parse(response.body) if response.success?
    end
  rescue Faraday::Error, JSON::ParserError
    nil
  end

  def connection
    Faraday.new(url: API_URL, request: { open_timeout: 2, timeout: 3 })
  end
end
