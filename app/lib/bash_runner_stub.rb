# frozen_string_literal: true

class BashRunnerStub
  class << self
    def execute(command)
      return ['abc1234', 0] if command.include?('rev-parse')

      return [mock_rubocop_output, 0] if command.include?('rubocop')

      return [mock_eslint_output, 0] if command.include?('eslint')

      ['', 0]
    end

    private

    def mock_rubocop_output
      '{"metadata":{},"files":[],"summary":{"offense_count":0,"inspected_file_count":1}}'
    end

    def mock_eslint_output
      '[]'
    end
  end
end
