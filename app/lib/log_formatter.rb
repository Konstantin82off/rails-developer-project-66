# frozen_string_literal: true

require 'json'

class LogFormatter
  class << self
    def format(raw_output, language)
      return 'No output' if raw_output.blank?
      return raw_output if raw_output == 'Test passed'

      parsed = parse_json(raw_output)
      return raw_output unless parsed

      case language.to_sym
      when :javascript
        EslintFormatter.format(parsed)
      when :ruby
        RubocopFormatter.format(parsed)
      else
        raw_output
      end
    end

    def parse_to_offenses(raw_output, language)
      return [] if raw_output.blank? || raw_output == 'Test passed'

      parsed = parse_json(raw_output)
      return [] unless parsed

      case language.to_sym
      when :javascript
        EslintFormatter.parse_offenses(parsed)
      when :ruby
        RubocopFormatter.parse_offenses(parsed)
      else
        []
      end
    end

    def count_offenses(raw_output, language)
      return 0 if raw_output.blank? || raw_output == 'Test passed'

      parsed = parse_json(raw_output)
      return 0 unless parsed

      case language.to_sym
      when :javascript
        EslintFormatter.count_offenses(parsed)
      when :ruby
        RubocopFormatter.count_offenses(parsed)
      else
        0
      end
    end

    private

    def parse_json(output)
      JSON.parse(output)
    rescue JSON::ParserError
      nil
    end
  end

  # ESLint formatter module
  module EslintFormatter
    module_function

    def format(results)
      return 'No offenses detected' if results.empty?

      output = ''
      results.each do |file|
        next if file['messages'].empty?

        relative_path = extract_relative_path(file['filePath'])
        output += "\n📄 #{relative_path}:\n"
        file['messages'].each do |message|
          output += "  Line #{message['line']}: #{message['message']} (#{message['ruleId']})\n"
        end
      end
      output.presence || 'No offenses detected'
    end

    def parse_offenses(results)
      return [] unless results.is_a?(Array)

      offenses = []
      results.each do |file|
        relative_path = extract_relative_path(file['filePath'])
        file['messages'].each do |message|
          offenses << {
            file: relative_path,
            message: message['message'],
            rule: message['ruleId'],
            line_column: "Line #{message['line']}"
          }
        end
      end
      offenses
    end

    def count_offenses(parsed)
      return 0 unless parsed.is_a?(Array)

      parsed.sum { |file| file['errorCount'].to_i + file['warningCount'].to_i }
    end

    # Публичный метод, так как module_function делает все методы публичными
    def extract_relative_path(full_path)
      # Удаляем всё до tmp/repositories/<id>/<check_id>/
      full_path.gsub(%r{^.*/tmp/repositories/\d+/\d+/}, '')
    end
  end

  # RuboCop formatter module
  module RubocopFormatter
    module_function

    def format(parsed)
      return 'No output' unless parsed.is_a?(Hash)

      files = parsed['files']
      return 'No offenses detected' if files.blank?

      build_output(files)
    end

    def parse_offenses(parsed)
      return [] unless parsed.is_a?(Hash)

      files = parsed['files']
      return [] if files.blank?

      offenses = []
      files.each do |file|
        relative_path = extract_relative_path(file['path'])
        file['offenses'].each do |offense|
          location = offense['location']
          offenses << {
            file: relative_path,
            message: offense['message'],
            rule: offense['cop_name'],
            line_column: "Line #{location['line']}, Column #{location['column']}"
          }
        end
      end
      offenses
    end

    def count_offenses(parsed)
      return 0 unless parsed.is_a?(Hash)

      parsed.dig('summary', 'offense_count') || 0
    end

    def extract_relative_path(full_path)
      # Удаляем tmp/repositories/<id>/<check_id>/ из начала пути
      full_path.gsub(%r{^tmp/repositories/\d+/\d+/}, '')
    end

    private

    def build_output(files)
      output = ''
      files.each do |file|
        next if file['offenses'].blank?

        relative_path = extract_relative_path(file['path'])
        output += "\n📄 #{relative_path}:\n"
        file['offenses'].each do |offense|
          location = offense['location']
          output += "  Line #{location['line']}: #{offense['message']} (#{offense['cop_name']})\n"
        end
      end
      output.presence || 'No offenses detected'
    end
  end
end
