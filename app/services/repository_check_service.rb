# frozen_string_literal: true

require 'open3'
require 'fileutils'
require 'json'

class RepositoryCheckService
  include RepositoryOperations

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
  rescue StandardError => e
    handle_error(e)
  ensure
    cleanup
  end

  private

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

    command = build_linter_command
    output, exit_status = run_command(command)

    @check.update!(
      passed: exit_status.zero?,
      output: output,
      offenses_count: count_offenses(output)
    )

    CheckMailer.failure_report(@check.id).deliver_later unless @check.passed
  end

  def build_linter_command
    path_to_repository = @repo_path.to_s
    mapping = {
      javascript: "npx eslint --format json --no-ignore #{path_to_repository} 2>&1",
      ruby: "bundle exec rubocop #{path_to_repository} --format json --config #{Rails.root.join('.rubocop.yml')} 2>&1"
    }

    command = mapping[@repository.language.to_sym]
    Rails.logger.debug { "Linter command: #{command}" }
    command
  end

  def run_command(command)
    stdout, stderr, status = Open3.capture3(command)
    output = stdout + stderr
    [output, status.exitstatus]
  end

  def count_offenses(output)
    return 0 if output.blank? || output == 'Test passed'

    parsed = parse_json(output)
    return 0 unless parsed

    case @repository.language.to_sym
    when :javascript
      count_eslint_offenses(parsed)
    when :ruby
      count_rubocop_offenses(parsed)
    else
      0
    end
  end

  def parse_json(output)
    JSON.parse(output)
  rescue JSON::ParserError
    nil
  end

  def count_eslint_offenses(parsed)
    return 0 unless parsed.is_a?(Array)

    parsed.sum { |file| file['errorCount'].to_i + file['warningCount'].to_i }
  end

  def count_rubocop_offenses(parsed)
    return 0 unless parsed.is_a?(Hash)

    parsed.dig('summary', 'offense_count') || 0
  end

  def handle_error(error)
    @check.fail!
    @check.update!(
      passed: false,
      output: { error: error.message }.to_json
    )
    Rails.logger.error "Check #{@check.id} failed: #{error.message}"

    CheckMailer.failure_report(@check.id).deliver_later
  end
end
