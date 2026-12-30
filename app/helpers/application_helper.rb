module ApplicationHelper
  def parameterize_language(lang)
    lang.gsub(/\+/, 'p').gsub(/\#/, 'sharp').parameterize if lang
  end

  def contributors_in(year)
    Contribution.publicly_visible.valid_date_range(year).load.map(&:user_id).uniq.length
  end

  def contributions_in(year)
    Contribution.publicly_visible.valid_date_range(year).count
  end

  def projects_in(year)
    Contribution.publicly_visible.valid_date_range(year).select(:repo_name).map(&:repo_name).uniq.count
  end

  def available_locales
    %w(en es el pt_br fi fr de ru uk th it nb ta tr zh_Hans zh_Hant ja cs hi pl)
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
        strikethrough: true,
        shortcodes: true
      }
    }
    Commonmarker.to_html(str, options: options).html_safe
  end

  # Replaces :shortcode: with its emoji in plain text, leaving unknown codes alone.
  def emojify(text)
    h(text).gsub(/:[\w+-]+:/) do |code|
      emoji = strip_tags(Commonmarker.to_html(code, options: { extension: { shortcodes: true } })).strip
      emoji.ascii_only? ? code : emoji
    end.html_safe
  end
end
