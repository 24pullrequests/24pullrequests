module PullRequestHelpers
  def mock_issue
    {
      'state'    => 'closed',
      'comments' => '5'
    }
  end
end

RSpec.configure do |config|
  config.include PullRequestHelpers
end
