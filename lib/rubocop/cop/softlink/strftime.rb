# frozen_string_literal: true

module RuboCop
  module Cop
    module Softlink
      # Flags any `.strftime(...)` call, including the safe-navigation form.
      #
      # Use `I18n.l` for dates and times a person reads, so formats follow the locale. A machine format
      # (a filename, a wire format) is a legitimate use: put those files in the project's `Exclude` for this cop.
      #
      # @example
      #   # bad
      #   order.placed_at.strftime("%d/%m/%Y")
      #
      #   # good
      #   I18n.l(order.placed_at, format: :short)
      class Strftime < Base
        MSG = "Use `I18n.l` for dates a person reads; a machine format (filename, wire format) " \
              "belongs in a project `Exclude`."
        RESTRICT_ON_SEND = %i[strftime].freeze

        def on_send(node)
          return unless node.receiver

          add_offense(node.loc.selector)
        end
        alias on_csend on_send
      end
    end
  end
end
