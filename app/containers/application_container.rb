# frozen_string_literal: true

class ApplicationContainer
  extend Dry::Container::Mixin

  if Rails.env.test?
    register :bash_runner, -> { BashRunnerStub }
    register :git, -> { GitStub }
    register :github_client, -> { GithubClientStub }
  else
    register :bash_runner, -> { BashRunner }
    register :git, -> { Git }
    register :github_client, -> { Octokit::Client }
  end
end
