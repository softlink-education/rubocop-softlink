# frozen_string_literal: true

require "lint_roller"

module RuboCop
  module Softlink
    # Integrates the Softlink cops with RuboCop's plugin system (`plugins: rubocop-softlink`).
    class Plugin < LintRoller::Plugin
      def about
        LintRoller::About.new(
          name: "rubocop-softlink",
          version: VERSION,
          homepage: "https://github.com/softlink-education/rubocop-softlink",
          description: "Shared RuboCop configuration and custom cops for Softlink Education projects."
        )
      end

      def supported?(context)
        context.engine == :rubocop
      end

      def rules(_context)
        LintRoller::Rules.new(type: :path, config_format: :rubocop, value: CONFIG_DEFAULT)
      end
    end
  end
end
