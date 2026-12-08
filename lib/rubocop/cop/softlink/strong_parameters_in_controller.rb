# frozen_string_literal: true

module RuboCop
  module Cop
    module Softlink
      # Flags strong-parameter handling inside controllers: `params.permit(...)`, `params.require(...)`,
      # `.permit(...)` anywhere on a `params` chain, and `params.expect(...)` when any argument is a hash or
      # an array (for example `params.expect(order: [:name])`).
      #
      # A single-symbol `params.expect(:id)` is allowed, because reading a route segment is not permitting
      # attributes. A chain such as `params.require(:order).permit(:name)` is reported once, on `permit`.
      #
      # Writable attributes belong in the Pundit policy's `permitted_attributes`.
      #
      # This cop only runs in projects whose `Gemfile.lock` contains `pundit`.
      #
      # @example
      #   # bad
      #   params.require(:order).permit(:name)
      #   params.expect(order: [:name])
      #
      #   # good
      #   params.expect(:id)
      #   permitted_attributes(order)
      class StrongParametersInController < Base
        MSG = "Writable attributes belong in the Pundit policy's `permitted_attributes`, not in the controller."
        RESTRICT_ON_SEND = %i[permit require expect].freeze

        requires_gem "pundit"

        # @!method params?(node)
        def_node_matcher :params?, <<~PATTERN
          (send nil? :params)
        PATTERN

        def on_send(node)
          return unless node.receiver && offensive?(node)

          add_offense(node.loc.selector)
        end
        alias on_csend on_send

        private

        def offensive?(node)
          receiver = node.receiver
          return params_chain?(receiver) if node.method?(:permit)
          return false unless params?(receiver)

          node.method?(:require) ? !permitted_next?(node) : structured_arguments?(node)
        end

        def permitted_next?(node)
          node.parent&.send_type? && node.parent.receiver.equal?(node) && node.parent.method?(:permit)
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
