class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception

  helper_method :current_user, :logged_in?, :current_year, :admin?

  before_action :set_locale
  before_action :restrict_pages
  before_action :title

  def set_locale
    I18n.locale = cookies[:locale] || I18n.default_locale
  end

  def restrict_pages
    return head :bad_request unless params[:page].nil? || params[:page].is_a?(String)
    return unless json_request?
    return if params[:page].to_i <= 100

    render json: [], status: :forbidden
  end

  private

  def json_request?
    request.format.json?
  end

  def ensure_logged_in
    return ensure_pledged if logged_in?
    session[:pre_login_destination] = request.url
    redirect_to login_path,
                notice: t('.notice.not_logged_in',
                          default: 'You must be logged in to view this content.')
  end

  def ensure_pledged
    return true if current_user.pledged? || pledge_exempt?
    session[:pre_pledge_destination] = request.fullpath if request.get?
    redirect_to pledge_path
  end

  def pledge_exempt?
    false
  end

  def current_year
    @year ||= (params[:year].try(:to_i) || Tfpullrequests::Application.current_year)
  end

  def current_user
    @current_user ||= User.find_by_id(session[:user_id])
  end

  def logged_in?
    !!current_user
  end

  def admin?
    current_user.admin?
  end

  def title
    meta_title = []
    action = t("meta_titles.#{controller_name}.#{action_name}", default: nil)
    meta_title.push(action) if action.present?
    meta_title.push(object_name) if object_name.present?
    meta_title.push("|") if meta_title.any?
    meta_title.push(t("meta_titles.site_name", default: "24 Pull Requests"))
    @title = meta_title.join(" ")
  end

  def object_name; end
end
