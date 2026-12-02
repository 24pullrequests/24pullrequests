class PullRequestDownloader
  attr_reader :login, :oauth_token

  def initialize(login, oauth_token)
    @login = login
    @oauth_token = oauth_token
  end

  def pull_requests
    opened_pull_request_events.lazy.filter_map do |event|
      repo = event.repo.name
      number = event.payload.number
      pull_request = github_client.pull_request(repo, number)
      pull_request unless pull_request.base.repo.private
    rescue Octokit::NotFound, Octokit::RepositoryUnavailable => e
      Rails.logger.warn "Skipping pull request #{repo}##{number}: #{e.class}"
      nil
    end
  end

  def user_organisations
    @user_organisations ||= download_user_organisations
  end

  private

  def github_client
    @github_client ||= GithubClient.new(login, oauth_token)
  end

  def opened_pull_request_events
    github_client.user_events.select do |e|
      event_date = e['created_at']
      e.type == 'PullRequestEvent' &&
        e[:public] &&
        e.payload.action == 'opened' &&
        event_date >= Contribution::EARLIEST_PULL_DATE &&
        event_date <= Contribution::LATEST_PULL_DATE
    end
  rescue => e
    Rails.logger.error "Pull requests: likely a GitHub API error occurred:\n"\
                       "#{e.inspect}"
    []
  end

  def download_user_organisations
    github_client.user_organizations.reject do |o|
      Rails.logger.info "Updating organisation: #{o.login}"
      o.login.match(/^coderwall-/)
    end
  rescue => e
    Rails.logger.error "Organisation error: likely a GitHub API error occurred:\n"\
                       "#{e.inspect}"
    []
  end
end
