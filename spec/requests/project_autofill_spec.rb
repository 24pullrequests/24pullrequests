require 'rails_helper'

describe 'Filling the project form from a GitHub repository', type: :request, js: true do
  let(:user) { create :user }

  before do
    mock_is_admin
    login user
  end

  it 'copies the repository details into the form' do
    %w(documentation tests design).each { |name| Label.create! name: name }
    allow_any_instance_of(RepoWithLabels).to receive(:call).and_return(
      data: {
        repository: { html_url: 'https://github.com/octocat/hello', name: 'hello', description: 'Says hello', language: 'Ruby' },
        labels: %w(documentation tests)
      },
      status: 200
    )

    visit new_project_path
    fill_in 'project_github_url', with: 'octocat/hello'
    click_link I18n.t('projects.autofill.button')

    expect(page).to have_field 'project_name', with: 'hello'
    expect(page).to have_field 'project_description', with: 'Says hello'
    expect(page).to have_select 'project_main_language', selected: 'Ruby'
    expect(page).to have_checked_field 'documentation'
    expect(page).to have_checked_field 'tests'
    expect(page).to have_unchecked_field 'design'
    expect(page).to have_link I18n.t('projects.autofill.button')
  end
end
