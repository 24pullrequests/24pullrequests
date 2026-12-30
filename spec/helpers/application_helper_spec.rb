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

    it 'renders emoji shortcodes' do
      expect(helper.format_markdown('Fixed it :tada:')).to eql("<p>Fixed it 🎉</p>\n")
    end
  end

  describe '#emojify' do
    it 'replaces shortcodes with emoji' do
      expect(helper.emojify(':rocket: Fast builds :+1:')).to eql('🚀 Fast builds 👍')
    end

    it 'leaves unknown shortcodes and other text alone' do
      expect(helper.emojify('ratio 1:2:3 :_nope_: :not_real:')).to eql('ratio 1:2:3 :_nope_: :not_real:')
    end

    it 'escapes HTML' do
      html = helper.emojify('<script>alert(1)</script> :tada:')

      expect(html).to eql('&lt;script&gt;alert(1)&lt;/script&gt; 🎉')
      expect(html).to be_html_safe
    end

    it 'returns an empty string for nil' do
      expect(helper.emojify(nil)).to eql('')
    end
  end
end
