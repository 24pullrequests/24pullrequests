class Downloader
  def initialize(user, access_token = user.token)
    @access_token = access_token
    @user = user
  end

  def get_organisations
    previous_orgs = user.organisations.all
    current_orgs = user_downloader.user_organisations

    current_orgs.map! do |org|
      organisation = Organisation.create_from_github(org)

      organisation.users << user unless organisation.users.include?(user)
      organisation.save
      organisation
    end
    (previous_orgs - current_orgs).each do |org|
      user.organisations.delete(org)
    end
  end

  def get_pull_requests
    user_downloader.pull_requests.each do |pr|
      user.with_lock do
        contribution = user.contributions.find_or_initialize_by(issue_url: pr.html_url)
        contribution.created_at = pr.created_at if contribution.new_record?
        contribution.update!(
          title: pr.title,
          body: pr.body,
          state: pr.state,
          merged: pr.merged,
          merged_by_id: pr.merged_by&.id,
          repo_name: pr.base.repo.full_name,
          language: pr.base.repo.language
        )
      end
    end
  end

  private

  attr_reader :user

  def user_downloader
    @user_downloader ||= Rails.application.config.pull_request_downloader.call(user.nickname, @access_token)
  end

  def gifted_any_today?
    user.gift_for(Time.zone.today).present?
  end

  def auto_gift_today(pull_request)
    user.gifts.create(contribution_id: pull_request.id, date: Time.zone.today)
  end
end
