# frozen_string_literal: true

module RuboCop
  module Cop
    module Softlink
      # For a cop that calls `requires_gem`. RuboCop reads the gems from the target project's `Gemfile.lock`
      # (or `gems.locked`), and skips a gated cop without a word when no lockfile is found, so a project can
      # believe it is protected when it is not. This warns on stderr, naming the skipped cop, once per RuboCop process
      # (parallel workers each warn, and a result-cache hit never invokes the cop, so it is silent then).
      #
      # The warning is only for a missing lockfile. A lockfile that does not list the gem is a deliberate
      # skip (the project does not use the gem) and stays silent. Results are never changed.
      module LockfileGated
        WARNING = "rubocop-softlink: %<cop>s was skipped because no Gemfile.lock (or gems.locked) was found for " \
                  "this project. It only runs when the lockfile lists %<gems>s. " \
                  "Run RuboCop from the project root, or commit the lockfile."

        @warned = []

        class << self
          # Cop names already warned about in this process, so each is reported once per process however many files are linted.
          attr_reader :warned
        end

        def relevant_file?(file)
          warn_missing_lockfile
          super
        end

        private

        def warn_missing_lockfile
          return unless @config.gem_versions_in_target.nil?
          return if LockfileGated.warned.include?(cop_name)

          LockfileGated.warned << cop_name
          warn format(WARNING, cop: cop_name, gems: gate_names)
        end

        def gate_names
          self.class.gem_requirements.keys.map { |gem| "`#{gem}`" }.join(", ")
        end
      end
    end
  end
end
