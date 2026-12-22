# Score facets for a GitHub repository, read from repos.ecosyste.ms.
# Returns nil when the request fails so the page can fall back to the stored score.
# Failed lookups are cached too, for a shorter time, so a missing or slow repo
# doesn't cost a request on every page view.
class RepoBreakdown
  API_URL = 'https://repos.ecosyste.ms'.freeze
  CACHE_TTL = 1.day
  FAILURE_TTL = 10.minutes
  FAILED = 'failed'.freeze
  FILES = %w[readme changelog contributing license code_of_conduct].freeze

  def initialize(repository)
    @repository = repository
  end

  def facets
    key = "repo_breakdown/#{@repository.downcase}"
    cached = Rails.cache.read(key)
    return if cached == FAILED
    return cached if cached

    result = build_facets
    Rails.cache.write(key, result || FAILED, expires_in: result ? CACHE_TTL : FAILURE_TTL)
    result
  end

  private

  def build_facets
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

  def fetch
    response = connection.get("/api/v1/hosts/GitHub/repositories/#{@repository}")
    JSON.parse(response.body) if response.success?
  rescue Faraday::Error, JSON::ParserError
    nil
  end

  def connection
    Faraday.new(url: API_URL, request: { open_timeout: 2, timeout: 3 })
  end
end
