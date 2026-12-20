module ApplicationHelper
  def escape_language(lang)
    url_encode(lang.downcase) if lang
  end

  def parameterize_language(lang)
    lang.gsub(/\+/, 'p').gsub(/\#/, 'sharp').parameterize if lang
  end

  def language_link(language, label = nil)
    language = if language.respond_to? :map
                 language.map(&method(:escape_language))
               else
                 escape_language language
               end
    label ||= [language].flatten.join(', ')
    link_to label, '#', data: { language: language }
  end

  def github_button(nickname)
    %(<iframe src="https://ghbtns.com/github-btn.html?user=#{nickname}&type=follow&count=true" allowtransparency="true" frameborder="0" scrolling="0" width="300" height="20"></iframe>).html_safe
  end

  def contributors_in(year)
    Contribution.publicly_visible.year(year).load.map(&:user_id).uniq.length
  end

  def contributions_in(year)
    Contribution.publicly_visible.year(year).count
  end

  def projects_in(year)
    Contribution.publicly_visible.year(year).select(:repo_name).map(&:repo_name).uniq.count
  end

  def current_path(locale = nil)
    path = request.env['REQUEST_PATH']
    path += "?locale=#{locale}" if locale.present?
    path
  end

  def available_locales
    %w(en es el pt_br fi fr de ru uk th it nb ta tr zh_Hans zh_Hant ja cs hi pl)
  end

  def current_translations
    @translations ||= I18n.backend.send(:translations)
    @translations[I18n.locale].with_indifferent_access
  end

  def mastodon_url
    'https://mastodon.social/@24pullrequests'
  end

  def unconfirmed_email?
    logged_in? && current_user.unconfirmed?
  end

  def format_markdown(str)
    return '' if str.blank?
    # Commonmarker 2.x has a new API
    # Options are now passed differently
    options = {
      parse: {
        smart: true
      },
      render: {
        github_pre_lang: true,
        hardbreaks: true,
        unsafe: false
      },
      extension: {
        tagfilter: true,
        autolink: true,
        table: true,
        strikethrough: true
      }
    }
    Commonmarker.to_html(str, options: options).html_safe
  end

  # Returns an explicit, timezone-aware UTC timestamp for contribution
  # created_at fields. Rendered as ISO8601 with a "Z" designator so the
  # browser (and the timeago plugin) parses it as an absolute instant rather
  # than the viewer's local time - which is what made contributions appear
  # "in the future" for anyone outside UTC. Falls back to the current time
  # when the contribution has no created_at yet (e.g. a new form).
  def contribution_created_at(contribution)
    (contribution.created_at || Time.current).iso8601
  end
end
