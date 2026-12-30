require 'rails_helper'

describe 'Contribution', type: :request do
  subject { page }

  before { mock_is_admin }

  describe 'viewing the list of users' do
    before do
      5.times { create :contribution }
      visit pull_requests_path
    end

    it { is_expected.to have_content '5 contributions already made!' }
  end

  describe 'paging through the list' do
    before do
      26.times { create :contribution }
      visit pull_requests_path
    end

    it 'links to the next page' do
      is_expected.to have_css '.pagination'
      click_link 'Next'

      expect(page).to have_css '.contribution', count: 1
    end
  end

  describe 'Users' do
    before do
      user = create :user
      project = create :project, github_url: 'https://github.com/octocat/hello'
      create :contribution, user: user, repo_name: 'octocat/hello'
      orphan = create :contribution, user_id: nil, repo_name: 'octocat/hello'
      orphan.update_column(:created_at, Contribution::PLEDGE_INTRODUCED - 1.year)
      visit project_path(project)
    end

    it 'Only show the image when there is a user' do
      expect(page.all('.contribution').length).to eq(2)
      expect(page.all('.contribution a.image').length).to eq(1)
    end
  end

  describe 'editing contributions as a guest' do
    let!(:contribution) { create :contribution }

    it 'asks them to log in' do
      visit edit_contribution_path(contribution)

      expect(current_path).to eq login_path
    end
  end

  describe 'editing contributions', js: true do
    let!(:user) { create :user }
    let!(:contribution) { create :contribution, :user => user, :state => nil }

    before do
      login user
    end

    context 'a logged-in user' do
      it 'should be able to edit contributions they have created' do
        visit user_path(user)

        click_on "Edit Contribution"

        find(:css, '.contribution_body textarea').text "New test"
        click_on 'Record your contribution'

        should have_content 'Contribution updated successfully!'
      end

      it 'can delete a contribution' do
        visit user_path(user)

        accept_confirm do
          click_on "Remove Contribution"
        end

        should have_content "Contribution removed successfully!"
      end

      it "should not be able to edit other user's contributions" do
        contribution.user_id = nil
        contribution.save
        visit edit_contribution_path(contribution)

        should have_content 'You can only edit contributions that you have created'
      end
    end
  end
  
  describe 'contribution times from a browser outside UTC', js: true do
    let!(:user) { create :user }
    let(:year) { Tfpullrequests::Application.current_year }
    let(:field) { '.js-contribution-date' }

    before do
      login user
      page.driver.browser.page.command('Emulation.setTimezoneOverride', timezoneId: 'Australia/Sydney')
    end

    it 'stores the picked local time as UTC' do
      visit new_contribution_path

      fill_in 'contribution_repo_name', with: 'octocat/hello'
      fill_in 'contribution_body', with: 'Fixed a bug'
      page.execute_script("document.querySelector('#{field}').value = '#{year}-12-10T15:30'")
      click_on 'Record your contribution'

      expect(page).to have_content 'octocat/hello'
      expect(user.contributions.last.created_at).to eq Time.utc(year, 12, 10, 4, 30)
    end

    it 'keeps the picked time when the form is shown again with an error' do
      visit new_contribution_path

      fill_in 'contribution_repo_name', with: 'octocat/hello'
      page.execute_script("document.querySelector('#{field}').value = '#{year}-12-10T15:30'")
      page.execute_script("document.querySelector('form.simple_form').noValidate = true")
      click_on 'Record your contribution'

      expect(page).to have_css '.contribution_body.has-error'
      expect(find(field).value).to eq "#{year}-12-10T15:30"

      fill_in 'contribution_body', with: 'Fixed a bug'
      click_on 'Record your contribution'

      expect(page).to have_content 'octocat/hello'
      expect(user.contributions.last.created_at).to eq Time.utc(year, 12, 10, 4, 30)
    end

    it 'keeps created_at unchanged when editing' do
      contribution = create :contribution, user: user, state: nil, created_at: Time.utc(year, 12, 10, 15, 30)

      visit edit_contribution_path(contribution)

      expect(find(field).value).to eq "#{year}-12-11T02:30"

      fill_in 'contribution_body', with: 'New test'
      click_on 'Record your contribution'

      expect(page).to have_content 'Contribution updated successfully!'
      expect(contribution.reload.created_at).to eq Time.utc(year, 12, 10, 15, 30)
    end
  end

  describe 'deleting the only manual contribution', js: true do
    let!(:user) { create :user }
    let!(:contribution) { create :contribution, :user => user, :state => nil }
    
    before do
      login user
      # Ensure this is the only contribution
      expect(user.contributions.count).to eq(1)
    end
    
    it 'can view profile page after deleting manual contribution' do
      # Delete the contribution
      visit user_path(user)
      
      accept_confirm do
        click_on "Remove Contribution"
      end
      
      should have_content "Contribution removed successfully!"
      
      # Visit the profile page again - this should not cause a 500 error
      visit user_path(user)
      
      # Check that we're on the profile page and it loaded properly
      should have_content user.nickname
      should_not have_content 'Edit Contribution'
      # Check that the contribution count is now 0
      should have_content "0 contributions"
    end
  end

  describe 'a stored issue_url that is not http or https' do
    let(:user) { create :user }

    it 'is not rendered as a link' do
      contribution = create :contribution, user: user, state: nil, repo_name: 'octocat/hello'
      contribution.update_column(:issue_url, 'javascript:alert(1)')

      [user_path(user), contribution_path(contribution), contributions_path].each do |path|
        visit path

        expect(page).to have_content 'octocat/hello'
        expect(page.body).not_to include 'javascript:alert(1)'
      end
    end
  end

  describe 'changing contributions the user cannot edit' do
    let(:user) { create :user }
    let(:not_authorized) { 'You can only edit contributions that you have created this year' }

    before { login user }

    it "does not update another user's contribution" do
      contribution = create :contribution, state: nil, body: 'original'

      page.driver.submit :patch, contribution_path(contribution), contribution: { body: 'changed' }

      expect(page).to have_content not_authorized
      expect(contribution.reload.body).to eq 'original'
    end

    it 'does not update a contribution from an earlier year' do
      contribution = create :contribution, user: user, state: nil, body: 'original'
      contribution.update_column(:created_at, 1.year.ago)

      page.driver.submit :patch, contribution_path(contribution), contribution: { body: 'changed' }

      expect(page).to have_content not_authorized
      expect(contribution.reload.body).to eq 'original'
    end

    it "does not delete another user's contribution" do
      contribution = create :contribution, state: nil

      page.driver.submit :delete, contribution_path(contribution), {}

      expect(page).to have_content not_authorized
      expect(Contribution.exists?(contribution.id)).to be true
    end
  end

  describe 'contribution bodies' do
    let(:user) { create :user }
    let(:body) { "Fixes the bug\n<!-- an embedded comment -->\n[the docs](https://example.com/docs)" }

    def expect_markdown_rendered
      expect(page).to have_content 'Fixes the bug'
      expect(page).not_to have_content 'an embedded comment'
      expect(page).to have_link 'the docs', href: 'https://example.com/docs'
    end

    it 'renders Markdown and drops HTML comments on the profile' do
      create :contribution, user: user, body: body

      visit user_path(user)

      expect_markdown_rendered
    end

    it 'renders Markdown and drops HTML comments in the shared contribution list' do
      project = create :project, name: 'octocat/hello', github_url: 'https://github.com/octocat/hello'
      create :contribution, user: user, body: body, repo_name: project.name

      visit project_path(project)

      expect_markdown_rendered
    end
  end
end
