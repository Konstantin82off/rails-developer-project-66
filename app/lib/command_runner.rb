# frozen_string_literal: true

require 'open3'

module CommandRunner
  def run_command(command)
    stdout, stderr, status = Open3.capture3(command)
    output = stdout + stderr
    [output, status.exitstatus]
  end
end
