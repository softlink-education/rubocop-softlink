# frozen_string_literal: true

module RuboCop
  module Cop
    module Softlink
      # Flags the `ActsAsTenant` calls that switch tenant scoping off, unless a comment gives the reason,
      # either on the line directly above or at the end of the same line:
      #
      # * `ActsAsTenant.without_tenant` (with or without a block)
      # * `ActsAsTenant.with_tenant(nil)`
      # * `ActsAsTenant.current_tenant = nil`
      #
      # Running without a tenant bypasses tenant scoping, so every use needs a stated reason. The reason must be
      # at least `MinReasonLength` characters (10) and must not be a placeholder such as `TODO`, `FIXME`, `XXX`,
      # `TBD` or `HACK`, nor a `rubocop:` directive. The cop checks that a reason exists, not that it is true.
      #
      # Out of scope: `unscoped` and other ways round the default scope (`default_scoped`, raw SQL) are ordinary
      # Active Record and are not flagged. A tenant set to something other than a literal `nil` is not flagged.
      #
      # This cop only runs in projects whose `Gemfile.lock` contains `acts_as_tenant`.
      # Without a `Gemfile.lock` it is skipped with a one-time warning on stderr (see `LockfileGated`).
      #
      # @example
      #   # bad
      #   ActsAsTenant.without_tenant { Account.count }
      #   ActsAsTenant.current_tenant = nil
      #   # TODO
      #   ActsAsTenant.with_tenant(nil) { Account.count }
      #
      #   # good
      #   # Platform-wide report: rows from every tenant are wanted.
      #   ActsAsTenant.without_tenant { Account.count }
      #
      #   # good
      #   ActsAsTenant.without_tenant { Account.count } # platform-wide report
      class WithoutTenantReason < Base
        include LockfileGated

        MSG = "`%<call>s` needs a comment on the line above or at the end of the line " \
              "saying why tenant scoping is bypassed (at least %<min>d characters, not a placeholder)."
        DEFAULT_MIN_REASON_LENGTH = 10
        PLACEHOLDER = /\A(?:todo|fixme|xxx|tbd|hack|rubocop:)/i
        RESTRICT_ON_SEND = %i[without_tenant with_tenant current_tenant=].freeze

        requires_gem "acts_as_tenant"

        # @!method tenant_bypass(node)
        def_node_matcher :tenant_bypass, <<~PATTERN
          {
            (send (const {nil? cbase} :ActsAsTenant) :without_tenant ...)
            (send (const {nil? cbase} :ActsAsTenant) :with_tenant nil ...)
            (send (const {nil? cbase} :ActsAsTenant) :current_tenant= nil)
          }
        PATTERN

        def on_send(node)
          return unless tenant_bypass(node)
          return if reason_given?(node.first_line)

          add_offense(node, message: format(MSG, call: call_text(node), min: min_reason_length))
        end

        private

        def call_text(node)
          case node.method_name
          when :with_tenant then "ActsAsTenant.with_tenant(nil)"
          when :current_tenant= then "ActsAsTenant.current_tenant = nil"
          else "ActsAsTenant.without_tenant"
          end
        end

        def min_reason_length
          cop_config.fetch("MinReasonLength", DEFAULT_MIN_REASON_LENGTH)
        end

        def reason_given?(line)
          comment_on_line?(line) || comment_on_line?(line - 1, whole_line: true)
        end

        def comment_on_line?(line, whole_line: false)
          processed_source.comments.any? do |comment|
            comment.loc.line == line && reason?(comment.text.delete_prefix("#").strip) &&
              (!whole_line || processed_source.lines[line - 1].strip.start_with?("#"))
          end
        end

        def reason?(text)
          text.length >= min_reason_length && !text.match?(PLACEHOLDER)
        end
      end
    end
  end
end
