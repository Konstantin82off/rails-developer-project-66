# frozen_string_literal: true

require 'json'

class LogFormatter
  def self.format(raw_output, language)
    return 'No output' if raw_output.blank?
    return raw_output if raw_output == 'Test passed'

    begin
      parsed = JSON.parse(raw_output)

      case language.to_sym
      when :javascript
        format_eslint(parsed)
      when :ruby
        format_rubocop(parsed)
      else
        raw_output
      end
    rescue JSON::ParserError
      raw_output
    end
  end

  def self.count_offenses(output, language)
    return 0 if output.blank? || output == 'Test passed'

    parsed = parse_json(output)
    return 0 unless parsed

    case language.to_sym
    when :javascript
      count_eslint_offenses(parsed)
    when :ruby
      count_rubocop_offenses(parsed)
    else
      0
    end
  end

  class << self
    private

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

    def format_eslint(results)
      return 'No offenses detected' if results.empty?

      output = ''
      results.each do |file|
        next if file['messages'].empty?

        output += "\n📄 #{file['filePath'].split('/').last}:\n"
        file['messages'].each do |message|
          output += "  Line #{message['line']}: #{message['message']} (#{message['ruleId']})\n"
        end
      end
      output.presence || 'No offenses detected'
    end

    def format_rubocop(parsed)
      return 'No output' unless parsed.is_a?(Hash)

      files = parsed['files']
      return 'No offenses detected' if files.blank?

      build_rubocop_output(files)
    end

    def build_rubocop_output(files)
      output = ''
      files.each do |file|
        next if file['offenses'].blank?

        output += "\n📄 #{file['path'].split('/').last}:\n"
        file['offenses'].each do |offense|
          location = offense['location']
          output += "  Line #{location['line']}: #{offense['message']} (#{offense['cop_name']})\n"
        end
      end
      output.presence || 'No offenses detected'
    end
  end
end
