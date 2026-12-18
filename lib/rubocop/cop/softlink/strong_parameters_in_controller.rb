# frozen_string_literal: true

module RuboCop
  module Cop
    module Softlink
      # Flags strong-parameter handling inside controllers: `params.permit(...)`, `params.require(...)`,
      # `.permit(...)` anywhere on a `params` chain, and `params.expect(...)` when any argument is a hash or
      # an array (for example `params.expect(order: [:name])`).
      #
      # Also flags the calls that bypass strong parameters altogether: `permit!`, `to_unsafe_h` and
      # `to_unsafe_hash` on a `params` chain.
      #
      # A single-symbol `params.expect(:id)` is allowed, because reading a route segment is not permitting
      # attributes. A chain such as `params.require(:order).permit(:name)` is reported once, on `permit`.
      #
      # Writable attributes belong in the Pundit policy's `permitted_attributes`.
      #
      # This cop only runs in projects whose `Gemfile.lock` contains `pundit`.
      # Without a `Gemfile.lock` it is skipped with a one-time warning on stderr (see `LockfileGated`).
      #
      # @example
      #   # bad
      #   params.require(:order).permit(:name)
      #   params.expect(order: [:name])
      #   params.permit!
      #   params.to_unsafe_h
      #
      #   # good
      #   params.expect(:id)
      #   permitted_attributes(order)
      class StrongParametersInController < Base
        include LockfileGated

        MSG = "Writable attributes belong in the Pundit policy's `permitted_attributes`, not in the controller."
        UNSAFE_MSG = "`%<method>s` bypasses strong parameters. " \
                     "Writable attributes belong in the Pundit policy's `permitted_attributes`."
        UNSAFE_METHODS = %i[permit! to_unsafe_h to_unsafe_hash].freeze
        RESTRICT_ON_SEND = [:permit, :require, :expect, *UNSAFE_METHODS].freeze

        requires_gem "pundit"

        # @!method params?(node)
        def_node_matcher :params?, <<~PATTERN
          (send nil? :params)
        PATTERN

        def on_send(node)
          return unless node.receiver && offensive?(node)

          add_offense(node.loc.selector, message: message_for(node))
        end
        alias on_csend on_send

        private

        def message_for(node)
          return MSG unless UNSAFE_METHODS.include?(node.method_name)

          format(UNSAFE_MSG, method: node.method_name)
        end

        def offensive?(node)
          receiver = node.receiver
          return params_chain?(receiver) if UNSAFE_METHODS.include?(node.method_name)
          return params_chain?(receiver) if node.method?(:permit)
          return false unless params?(receiver)

          node.method?(:require) ? !permitted_next?(node) : structured_arguments?(node)
        end

        def permitted_next?(node)
          parent = node.parent
          parent&.send_type? && parent.receiver.equal?(node) && %i[permit permit!].include?(parent.method_name)
        end

        def structured_arguments?(node)
          node.arguments.any? { |argument| argument.type?(:hash, :array) }
        end

        def params_chain?(node)
          node = node.receiver while node&.call_type? && !params?(node)
          params?(node)
        end
      end
    end
  end
end
