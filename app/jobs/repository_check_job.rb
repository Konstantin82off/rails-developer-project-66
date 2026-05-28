# frozen_string_literal: true

class RepositoryCheckJob < ApplicationJob
  queue_as :default
  retry_on StandardError, wait: 5.seconds, attempts: 3

  def perform(check_id)
    check = Repository::Check.find(check_id)
    repository = check.repository

    RepositoryService.ensure_clone_url!(repository)

    RepositoryCheckService.check(check)
  end
end
