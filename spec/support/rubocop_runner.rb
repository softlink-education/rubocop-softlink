# frozen_string_literal: true

require "json"
require "stringio"

# Runs a real RuboCop over files written into the isolated working directory, through a real
# `RuboCop::ConfigLoader` reading the gem's `rubocop.yml` via `inherit_gem`.
module RubocopRunner
  INHERIT_CONFIG = <<~YAML
    inherit_gem:
      rubocop-softlink: rubocop.yml
    inherit_mode:
      merge:
        - Exclude
    AllCops:
      NewCops: disable
      TargetRubyVersion: 3.4
  YAML

  LOCKFILE = "GEM\n  remote: https://rubygems.org/\n  specs:\n%<specs>s\nPLATFORMS\n  ruby\n\n" \
             "DEPENDENCIES\n%<dependencies>s"

  def write_project(files)
    File.write(".rubocop.yml", INHERIT_CONFIG)
    files.each do |path, content|
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, content)
    end
  end

  # A real Gemfile.lock in the project, which is what `requires_gem` reads.
  def write_lockfile(*gems)
    specs = gems.map { |name| "    #{name} (1.0.0)\n" }.join
    dependencies = gems.map { |name| "  #{name}\n" }.join
    File.write("Gemfile.lock", format(LOCKFILE, specs: specs, dependencies: dependencies))
  end

  # @return [Array<Hash>] offenses as hashes with "cop_name", "message", "location"
  def run_rubocop(*cops, paths: ["."])
    output = capture_streams do
      RuboCop::CLI.new.run(["--format", "json", "--cache", "false", "--only", cops.join(","), *paths])
    end
    JSON.parse(output).fetch("files").flat_map { |file| file["offenses"].map { |o| o.merge("path" => file["path"]) } }
  end

  def offenses_for(cop, path)
    run_rubocop(cop).select { |offense| offense["cop_name"] == cop && offense["path"] == path }
  end

  # Everything RuboCop wrote to stderr during the last `run_rubocop` (configuration warnings, notices).
  def rubocop_stderr
    @rubocop_stderr.to_s
  end

  private

  def capture_streams(&)
    out = StringIO.new
    err = StringIO.new
    swap_streams(out, err, &)
    @rubocop_stderr = err.string
    out.string
  end

  def swap_streams(out, err)
    original = [$stdout, $stderr]
    assign_streams(out, err)
    yield
  ensure
    assign_streams(*original)
  end

  def assign_streams(out, err)
    $stdout = out
    $stderr = err
  end
end
