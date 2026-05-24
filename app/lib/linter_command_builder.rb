# frozen_string_literal: true

module LinterCommandBuilder
  def build_linter_command(repo_path, language)
    mapping = {
      javascript: "npx eslint --format json --no-ignore #{repo_path} 2>&1",
      ruby: "bundle exec rubocop #{repo_path} --format json --config #{Rails.root.join('.rubocop.yml')} 2>&1"
    }

    command = mapping[language.to_sym]
    Rails.logger.debug { "Linter command: #{command}" }
    command
  end
end
