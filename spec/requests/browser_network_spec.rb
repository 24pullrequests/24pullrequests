require 'rails_helper'

describe 'Browser network isolation', type: :request, js: true do
  it 'loads the local application but blocks external requests' do
    visit login_path
    expect(page).to have_button(I18n.t('homepage.login_with_github'))

    url = 'https://example.invalid/browser-network-spec'
    result = page.evaluate_async_script(<<~JS, url)
      var done = arguments[arguments.length - 1];
      fetch(arguments[0], { mode: 'no-cors' }).then(
        function() { done('loaded'); },
        function() { done('blocked'); }
      );
    JS
    expect(result).to eq('blocked')

    request = page.driver.current_page.network.traffic.find { |exchange| exchange.url == url }
    expect(request).to be_blocked
  end
end
