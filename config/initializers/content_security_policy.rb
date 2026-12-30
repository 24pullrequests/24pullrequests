# Be sure to restart your server when you modify this file.

# https://guides.rubyonrails.org/security.html#content-security-policy-header

Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src     :self
    policy.script_src      :self, 'https://openlayers.org'
    # Views and the JavaScript plugins set style attributes.
    policy.style_src       :self, :unsafe_inline, 'https://fonts.googleapis.com', 'https://openlayers.org'
    policy.font_src        :self, :data, 'https://fonts.gstatic.com'
    # Avatars, map tiles, emoji and images in contribution Markdown come from many hosts.
    policy.img_src         :self, :data, :https
    policy.connect_src     :self
    policy.object_src      :none
    policy.frame_src       :none
    policy.frame_ancestors :none
    policy.base_uri        :self
    # The login form posts to /auth/github, which redirects to github.com.
    policy.form_action     :self, 'https://github.com'
  end

  config.content_security_policy_nonce_generator = ->(_request) { SecureRandom.base64(16) }
  config.content_security_policy_nonce_directives = %w(script-src)

  config.content_security_policy_report_only = true
end
