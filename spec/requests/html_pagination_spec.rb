require 'rails_helper'

describe 'Pagination', type: :request do
  subject { page }

  it 'pages through users' do
    create_list :user, User.default_per_page + 1

    visit users_path
    is_expected.to have_css '.avatar-list li', count: User.default_per_page

    click_link '2'
    is_expected.to have_css '.avatar-list li', count: 1
  end

  it 'pages through organisations' do
    create_list :organisation, Organisation.default_per_page + 1

    visit organisations_path
    is_expected.to have_css '.avatar-list li', count: Organisation.default_per_page

    click_link '2'
    is_expected.to have_css '.avatar-list li', count: 1
  end

  it 'pages through projects and keeps the label filter' do
    label = Label.create! name: 'tests'
    create_list(:project, Project.default_per_page + 1).each { |project| project.labels << label }
    create :project, name: 'Unlabelled'

    visit projects_path(project: { labels: ['tests'] })
    is_expected.to have_css '#projects .project', count: Project.default_per_page

    click_link '2'
    is_expected.to have_css '#projects .project', count: 1
    is_expected.not_to have_content 'Unlabelled'
  end

  it 'invites a suggestion when no project matches' do
    visit projects_path

    is_expected.to have_link I18n.t('projects.suggest_link_text'), href: new_project_path
  end
end
