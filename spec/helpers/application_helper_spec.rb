require 'rails_helper'

describe ApplicationHelper, type: :helper do

  describe '#parameterize_language' do
    it 'parameterizes a language param' do
      expect(helper.parameterize_language('Foo Bar')).to eql('foo-bar')
    end

    it 'parameterizes a language param including a hash' do
      expect(helper.parameterize_language('C#')).to eql('csharp')
    end

    it 'parameterizes a language param including a plus' do
      expect(helper.parameterize_language('C++')).to eql('cpp')
    end
  end

  describe '#language_link' do
    it 'returns a link for a language' do
      expect(helper.language_link('C#')).to eql('<a data-language="c%23" href="#">c%23</a>')
    end

    it 'returns a link with a label' do
      expect(helper.language_link('C#', 'Foobar')).to eql('<a data-language="c%23" href="#">Foobar</a>')
    end

    it 'returns a link for multiple languages' do
      expect(helper.language_link(['C#', 'Ruby'], 'Foobar')).to eql('<a data-language="[&quot;c%23&quot;,&quot;ruby&quot;]" href="#">Foobar</a>')
    end

    it 'returns a link for multiple languages without a label' do
      expect(helper.language_link(['C#', 'Ruby'])).to eql('<a data-language="[&quot;c%23&quot;,&quot;ruby&quot;]" href="#">c%23, ruby</a>')
    end
  end

  describe '#github_button' do
    it 'renders the follow button for a nickname' do
      expect(helper.github_button('akira')).to include('https://ghbtns.com/github-btn.html?user=akira&type=follow&count=true')
    end

    it 'encodes values that could break out of the src attribute' do
      html = helper.github_button('x" onload="alert(document.domain)" a="')

      expect(html).to include('user=x%22')
      expect(html).not_to include('onload="alert')
    end
  end

  describe 'stats' do
    let(:user) { create(:user) }
    let(:last_year) { DateTime.now.year - 1 }

    before do
      3.times { create(:contribution, user: user, repo_name: 'test_repo', created_at: DateTime.now - 1.year) }
    end

    it 'contributors_in(year)' do
      2.times { create(:contribution, created_at: DateTime.now - 1.year) }

      expect(helper.contributors_in(last_year)).to eq(3)
    end

    it 'contributions_in(year)' do
      3.times { create(:contribution) }

      expect(helper.contributions_in(last_year)).to eq(3)
    end

    it 'projects_in(year)' do
      create(:contribution, repo_name: '24pullrequests', created_at: DateTime.now - 1.year)

      expect(helper.projects_in(last_year)).to eq(2)
    end

    it 'ignores contributions outside the campaign date range' do
      create(:contribution, repo_name: 'other_repo', created_at: DateTime.new(last_year, 12, 25, 0, 0, 0))

      expect(helper.contributors_in(last_year)).to eq(1)
      expect(helper.contributions_in(last_year)).to eq(3)
      expect(helper.projects_in(last_year)).to eq(1)
    end
  end

  describe '#format_markdown' do
    it 'renders new lines and carriage returns as hard breaks' do
      expect(helper.format_markdown("Test\nNew Line\rCarriage Return")).to eql("<p>Test<br />\nNew Line<br />\nCarriage Return</p>\n")
    end
  end
end
