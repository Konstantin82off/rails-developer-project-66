# frozen_string_literal: true

require 'json'

module OffenseCounter
  def count_offenses(output, language)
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
end
