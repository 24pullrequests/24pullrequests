require 'rails_helper'

describe ConfirmationMailer, type: :mailer do
  describe 'confirmation' do
    let(:token) { 'abcdefg12345' }
    let(:user) do
      build_stubbed(:user, nickname:           'David',
                           email:              'david@example.com',
                           confirmation_token: token)
    end
    let(:mail) { ConfirmationMailer.confirmation(user) }

    it 'renders the subject' do
      expect(mail.subject).to eq '[24 Pull Requests] Email Confirmation'
    end

    it 'renders the receiver email' do
      expect(mail.to).to eq [user.email]
    end

    it 'renders the sender email' do
      expect(mail['From'].to_s).to eq '24 Pull Requests <info@24pullrequests.com>'
    end

    it 'uses nickname' do
      expect(mail.body.encoded).to match(user.nickname)
    end

    it 'includes the confirmation token' do
      expect(mail.body.encoded).to match(token)
    end
  end
end
