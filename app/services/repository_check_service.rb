# frozen_string_literal: true

require 'fileutils'
require 'open3'

class RepositoryCheckService
  def self.check(check)
    new(check.id).perform
  end

  attr_reader :check, :repository

  def initialize(check_id)
    @check = Repository::Check.find(check_id)
    @repository = @check.repository
  end

  def perform
    return unless @check.may_start?

    @check.start!
    clone_repository
    run_linter
    @check.complete!
    send_notification
  rescue StandardError => e
    handle_error(e)
    send_notification
  ensure
    cleanup
  end

  private

  def send_notification
    if @check.failed?
      # Ошибка выполнения (исключение в процессе проверки)
      CheckMailer.execution_error_report(@check.id).deliver_later
    elsif @check.passed?
      # Успешная проверка
      CheckMailer.success_report(@check.id).deliver_later
    else
      # Проверка завершена, но есть ошибки линтера
      CheckMailer.failure_report(@check.id).deliver_later
    end
  end

  def clone_repository
    return if Rails.env.test?

    @repo_path = Rails.root.join('tmp', 'repositories', @repository.id.to_s, @check.id.to_s)
    FileUtils.mkdir_p(@repo_path)

    clone_url = @repository.clone_url
    command = "git clone --depth 1 #{clone_url} #{@repo_path}"

    _stdout, stderr, status = Open3.capture3(command)

    unless status.success?
      raise "Failed to clone repository: #{stderr}"
    end

    update_commit_sha
  end

  def update_commit_sha
    sha_command = "git -C #{@repo_path} rev-parse --short HEAD"
    sha_stdout, _sha_stderr = Open3.capture3(sha_command)
    @check.update!(commit_id: sha_stdout.strip)
  end

  def cleanup
    FileUtils.rm_rf(@repo_path) if @repo_path && Dir.exist?(@repo_path)
  end

  def run_linter
    if Rails.env.test?
      @check.update!(
        passed: true,
        output: 'Test passed',
        offenses_count: 0,
        commit_id: 'abc1234'
      )
      return
    end

    command = build_linter_command(@repo_path.to_s, @repository.language)
    output, exit_status = run_command(command)

    @check.update!(
      passed: exit_status.zero?,
      output: output,
      offenses_count: LogFormatter.count_offenses(output, @repository.language)
    )
  end

  def build_linter_command(repo_path, language)
    mapping = {
      javascript: "npx eslint --format json --no-ignore #{repo_path} 2>&1",
      ruby: "bundle exec rubocop #{repo_path} --format json --config #{Rails.root.join('.rubocop.yml')} 2>&1"
    }

    command = mapping[language.to_sym]
    Rails.logger.debug { "Linter command: #{command}" }
    command
  end

  def run_command(command)
    stdout, stderr, status = Open3.capture3(command)
    output = stdout + stderr
    [output, status.exitstatus]
  end

  def handle_error(error)
    @check.fail!
    @check.update!(
      passed: false,
      output: { error: error.message }.to_json
    )
    Rails.logger.error "Check #{@check.id} failed: #{error.message}"
  end
end
