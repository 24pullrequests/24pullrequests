require 'rails_helper'

describe 'Projects', type: :request do
  let(:user) { create :user, email_frequency: 'daily' }
  subject { page }

  before do
    mock_is_admin
  end

  describe 'project index' do
    before do
      2.times { create :project }
      visit projects_path
    end

    it { is_expected.to have_content '2 Suggested Projects' }
  end

  describe 'project show' do
    let(:project) { create :project, name: 'octocat/hello', github_url: 'https://github.com/octocat/hello', contribulator: 17 }
    let(:ecosystems_url) { 'https://repos.ecosyste.ms/api/v1/hosts/GitHub/repositories/octocat/hello' }

    it 'shows a score breakdown from repos.ecosyste.ms to logged out visitors' do
      stub_request(:get, ecosystems_url).to_return(
        status: 200,
        headers: { 'Content-Type' => 'application/json' },
        body: {
          fork: false,
          description: 'Hello',
          homepage: nil,
          has_issues: true,
          metadata: {
            files: {
              readme: 'README.md',
              changelog: nil,
              contributing: 'CONTRIBUTING.md',
              license: 'LICENSE',
              code_of_conduct: nil
            }
          }
        }.to_json
      )
      visit project_path(project)
      within '.score-breakdown' do
        is_expected.to have_css 'li', count: 9
        is_expected.to have_content 'Fork: No'
        is_expected.to have_content 'Description: Yes'
        is_expected.to have_content 'Homepage: No'
        is_expected.to have_content 'Issues enabled: Yes'
        is_expected.to have_content 'README: Yes'
        is_expected.to have_content 'Changelog: No'
        is_expected.to have_content 'Contributing guide: Yes'
        is_expected.to have_content 'License: Yes'
        is_expected.to have_content 'Code of conduct: No'
        is_expected.to have_link 'repos.ecosyste.ms', href: 'https://repos.ecosyste.ms'
      end
    end

    it 'renders only the stored score when repos.ecosyste.ms fails' do
      stub_request(:get, ecosystems_url).to_timeout
      visit project_path(project)
      expect(page.status_code).to eq(200)
      is_expected.to have_content 'Contribulator score: 17'
      is_expected.to_not have_css '.score-breakdown'
    end

    context 'with a real cache store' do
      before { allow(Rails).to receive(:cache).and_return(ActiveSupport::Cache::MemoryStore.new) }

      it 'requests repos.ecosyste.ms once for two visits' do
        stub_request(:get, ecosystems_url).to_return(status: 200, body: { fork: false }.to_json)
        2.times { visit project_path(project) }
        expect(a_request(:get, ecosystems_url)).to have_been_made.once
      end

      it 'caches a failed lookup for ten minutes' do
        stub_request(:get, ecosystems_url).to_return(status: 404)
        2.times { visit project_path(project) }
        expect(a_request(:get, ecosystems_url)).to have_been_made.once

        Timecop.travel(11.minutes.from_now) { visit project_path(project) }
        expect(a_request(:get, ecosystems_url)).to have_been_made.twice
      end
    end

    it 'is visible to logged out visitors and shows the project details' do
      visit project_path(project)
      is_expected.to have_content 'octocat/hello'
      is_expected.to have_title 'octocat/hello | 24 Pull Requests'
      is_expected.to have_content project.description
      is_expected.to have_content 'Contribulator score: 17'
      is_expected.to have_link 'View on GitHub', href: 'https://github.com/octocat/hello'
    end

    it 'lists the contributors and pull requests made to the project' do
      contributor = create :user
      create :contribution, user: contributor, repo_name: 'octocat/hello', title: 'Fix the typo'
      create :contribution, repo_name: 'someone/else', title: 'Unrelated change'
      visit project_path(project)
      is_expected.to have_content 'Pull requests (1)'
      is_expected.to have_link 'Fix the typo'
      is_expected.to have_link href: user_path(contributor.nickname)
      is_expected.to_not have_content 'Unrelated change'
    end

    it 'only links to http(s) urls' do
      project.update_columns(contributing_url: 'javascript:alert(1)', homepage: 'javascript:alert(2)')
      visit project_path(project)
      is_expected.to have_link 'View on GitHub'
      is_expected.to_not have_link I18n.t('projects.contributing')
      is_expected.to_not have_css 'a[href^="javascript:"]'
    end

    it 'links to the contributing guide when it is an http(s) url' do
      project.update_columns(contributing_url: 'https://github.com/octocat/hello/blob/main/CONTRIBUTING.md')
      visit project_path(project)
      is_expected.to have_link I18n.t('projects.contributing'), href: 'https://github.com/octocat/hello/blob/main/CONTRIBUTING.md'
    end

    it 'returns a 404 for a project that has been deactivated' do
      project.deactivate!
      visit project_path(project)
      expect(page.status_code).to eq(404)
    end

    it 'returns a 404 for a project that does not exist' do
      visit project_path(id: 0)
      expect(page.status_code).to eq(404)
    end

    it 'paginates the pull requests' do
      (1..26).each do |i|
        create :contribution, repo_name: 'octocat/hello', title: format('Fix-%02d', i), created_at: i.days.ago
      end
      visit project_path(project)
      is_expected.to have_content 'Pull requests (26)'
      is_expected.to have_link 'Fix-01'
      is_expected.to_not have_link 'Fix-26'
      is_expected.to have_css '.pagination'
      visit project_path(project, page: 2)
      is_expected.to have_link 'Fix-26'
      is_expected.to_not have_link 'Fix-01'
    end

    it 'explains when there are no contributions yet' do
      visit project_path(project)
      is_expected.to have_content I18n.t('projects.show.no_pull_requests')
    end

    it 'is linked to from the project index' do
      project
      visit projects_path
      click_link I18n.t('projects.show.details')
      expect(page).to have_current_path(project_path(project))
    end
  end

  describe 'suggesting a new project' do
    before do
      login user
      visit dashboard_path
    end

    it 'allows the user to suggest a project to contribute to' do
      client = double(:github_client)
      expect(GithubClient).to receive(:new).twice.with(user.nickname, user.token).and_return(client)
      expect(client).to receive(:repository).with("akira/24pullrequests")
      expect(client).to receive(:community_profile)

      click_link 'Suggest a project'
      fill_in 'Name', with: Faker::Lorem.words.first
      fill_in 'GitHub URL', with: 'http://github.com/akira/24pullrequests'
      fill_in 'Summary', with: Faker::Lorem.paragraphs.first[0..199]
      find(:css, '#project_main_language').find(:option, 'Ruby').select_option
      click_on 'Submit Project'

      click_on 'My Suggestions'
      is_expected.to have_content('akira/24pullrequests')
    end

    it 'rejects a javascript homepage' do
      client = double(:github_client, repository: nil, community_profile: nil)
      allow(GithubClient).to receive(:new).and_return(client)

      page.driver.submit :post, projects_path, project: {
        name: 'akira/24pullrequests',
        github_url: 'http://github.com/akira/24pullrequests',
        description: Faker::Lorem.paragraphs.first[0..199],
        main_language: 'Ruby',
        homepage: 'javascript:alert(1)'
      }

      expect(Project.count).to eq(0)
    end
  end

  describe 'filtering the project list', :js do

    context 'as logged-in user' do
      before do
        create :project, name: 'Ruby project', main_language: 'Ruby'
        create :project, name: 'Java project', main_language: 'Java'
        user.skills.create! language: 'Ruby'
        login user
        visit projects_path
      end

      it 'should show projects with the users languages by default' do
        within '#projects' do
          expect(page).to have_selector('.project-title', text: /Ruby project/i)
        end
      end

      it 'should display projects for any selected languages' do
        all('.icheckbox_line', text: 'Java').first.click

        within '#projects' do
          expect(page).to have_css('.ruby')
          expect(page).to have_css('.java')
        end
      end

      it 'should reset active filter when clicking "All Languages"' do
        all('.icheckbox_line', text: 'All Languages').first.click
        within '#projects' do
          expect(page).to have_css('.ruby')
          expect(page).to have_css('.java')
        end
      end

      # it 'should retain selected filters when requesting more pages' do
      #   pending 'This test is flaky'
      #   30.times do |i|
      #     create :project, name: "Ruby project #{i}", main_language: 'Ruby'
      #   end
      #   Project.count
      #   visit projects_path

      #   click_on 'More'
      #   all('#projects project').each { |project| expect(project) .to have_css('ruby') }
      # end
    end
  end

  describe 'editing suggested projects' do

    let!(:user_project) { create :project, name: 'Java project', main_language: 'Java', submitted_by: user }
    let!(:other_project) { create :project, name: 'Ruby project', main_language: 'Ruby' }

    before do
      login user
      visit my_suggestions_path
    end

    context 'a logged-in user' do
      it 'should be able to edit projects they have suggested' do
        within('.java') { click_on 'Edit' }

        find(:css, '#project_main_language').find(:option, 'Python').select_option
        click_on 'Submit Project'

        should have_content 'Project updated successfully!'
        expect(page).to have_css('.python')
      end

      it 'can deactivate a project' do
        first(:link, 'Deactivate').click

        is_expected.to have_content "#{user_project.name} has been deactivated."
      end

      it 'can delete a project' do
        first(:link, 'Deactivate').click
        is_expected.to have_content "#{user_project.name} has been deactivated."

        first(:link, 'Delete').click
        is_expected.to have_content "#{user_project.name} has been deleted."
      end
    end

    it "should not be able to edit other user's suggestions" do
      visit edit_project_path(other_project)

      is_expected.to have_content 'You can only edit projects you have suggested!'
    end
  end
end
