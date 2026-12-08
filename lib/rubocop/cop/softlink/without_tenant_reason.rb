# frozen_string_literal: true

module RuboCop
  module Cop
    module Softlink
      # Flags `ActsAsTenant.without_tenant` (with or without a block) unless a comment explains why,
      # either on the line directly above or at the end of the same line.
      #
      # Running without a tenant bypasses tenant scoping, so every use needs a stated reason.
      #
      # This cop only runs in projects whose `Gemfile.lock` contains `acts_as_tenant`.
      #
      # @example
      #   # bad
      #   ActsAsTenant.without_tenant { Account.count }
      #
      #   # good
      #   # Platform-wide report: rows from every tenant are wanted.
      #   ActsAsTenant.without_tenant { Account.count }
      #
      #   # good
      #   ActsAsTenant.without_tenant { Account.count } # platform-wide report
      class WithoutTenantReason < Base
        MSG = "`ActsAsTenant.without_tenant` needs a comment on the line above or at the end of the line " \
              "saying why tenant scoping is bypassed."
        RESTRICT_ON_SEND = %i[without_tenant].freeze

        requires_gem "acts_as_tenant"

        # @!method acts_as_tenant_without_tenant?(node)
        def_node_matcher :acts_as_tenant_without_tenant?, <<~PATTERN
          (send (const {nil? cbase} :ActsAsTenant) :without_tenant ...)
        PATTERN

        def on_send(node)
          return unless acts_as_tenant_without_tenant?(node)
          return if reason_given?(node.first_line)

          add_offense(node)
        end

        private

        def reason_given?(line)
          comment_on_line?(line) || comment_on_line?(line - 1, whole_line: true)
        end

        def comment_on_line?(line, whole_line: false)
          processed_source.comments.any? do |comment|
            comment.loc.line == line && comment.text.delete_prefix("#").strip != "" &&
              (!whole_line || processed_source.lines[line - 1].strip.start_with?("#"))
          end
        end
      end
    end
  end
end
