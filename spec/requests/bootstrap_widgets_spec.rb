require 'rails_helper'

describe 'Bootstrap widgets', type: :request, js: true do
  it 'opens the locale menu' do
    visit root_path

    expect(page).not_to have_css('.locale.open')
    find('#locale').trigger('click')
    expect(page).to have_css('.locale.open .dropdown-menu')
  end

  it 'switches tabs on a profile' do
    user = create :user
    create :contribution, user: user

    visit user_path(user)
    expect(page).to have_css('#contributions.active')

    find('#presents a', text: (Tfpullrequests::Application.current_year - 1).to_s).trigger('click')

    expect(page).not_to have_css('#contributions.active')
    expect(page).to have_css('.tab-pane.active', count: 1)
  end
end
