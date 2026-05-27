# frozen_string_literal: true

class RepositoryService
  def self.update_info_from_github(repository)
    client = github_client(repository.user.token)
    github_repo = client.repository(repository.github_id)

    language = github_repo.language&.downcase

    # Если язык не поддерживается - удаляем репозиторий
    unless Repository::SUPPORTED_LANGUAGES.include?(language)
      repository.destroy
      Rails.logger.info "Repository #{repository.github_id} deleted: unsupported language #{language}"
      return
    end

    # Обновляем репозиторий данными из GitHub
    update_repository_from_github(repository, github_repo)

    # Создаём проверку
    check = repository.checks.create!(commit_id: 'pending', passed: false, aasm_state: 'created')
    RepositoryCheckJob.perform_later(check.id)
  end

  # Обновляет clone_url и ssh_url, если они отсутствуют
  def self.ensure_clone_url!(repository)
    return if repository.clone_url.present?

    client = github_client(repository.user.token)
    github_repo = client.repository(repository.github_id)
    update_repository_from_github(repository, github_repo)
  end

  def self.update_repository_from_github(repository, github_repo)
    repository.update!(
      name: github_repo.name,
      full_name: github_repo.full_name,
      language: github_repo.language&.downcase,
      clone_url: github_repo.clone_url,
      ssh_url: github_repo.ssh_url
    )
  end

  def self.github_client(token)
    client_class = ApplicationContainer[:github_client]
    client_class.new(access_token: token, auto_paginate: true)
  end
end
