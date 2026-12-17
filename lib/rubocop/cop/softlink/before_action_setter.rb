# frozen_string_literal: true

module RuboCop
  module Cop
    module Softlink
      # Flags `before_action :foo` (and the `prepend_`/`append_` variants) when `foo` is defined in the same
      # class and its body is nothing but an instance-variable assignment (`@x = ...` or `@x ||= ...`).
      #
      # Such a filter is a setter, not a guard: use a memoized private reader instead, so the value is loaded
      # where it is used and no hidden state is shared between the filter and the action.
      #
      # Guard filters are not flagged. A filter counts as a guard when its body is not a single assignment
      # (it calls something, raises, renders, redirects, has several statements), or when the assigned
      # expression authorizes, raises, renders, redirects or responds with `head`.
      #
      # When converting a setter to a lazy reader, confirm that authorization still runs on every action: a
      # `before_action` that loads a scoped record (`current_user.orders.find(params[:id])`,
      # `policy_scope(Order).find(...)`) also acts as an implicit access check, because it raises
      # `RecordNotFound` before the action runs, and a reader that the action never calls drops that check.
      # Add an explicit `authorize` (or a guard filter) in the action or a guard `before_action`.
      #
      # @example
      #   # bad
      #   before_action :set_post
      #
      #   def set_post
      #     @post = Post.find(params[:id])
      #   end
      #
      #   # good
      #   def post
      #     @post ||= Post.find(params[:id])
      #   end
      #
      #   # good (a guard)
      #   before_action :require_login
      #
      #   def require_login
      #     redirect_to login_path unless current_user
      #   end
      class BeforeActionSetter < Base
        MSG = "`%<name>s` only assigns an instance variable: use a memoized private reader instead."
        RESTRICT_ON_SEND = %i[before_action prepend_before_action append_before_action].freeze
        GUARD_METHODS = %i[
          authorize authorize! render redirect_to redirect_back redirect_back_or_to head raise fail
        ].freeze

        def on_send(node)
          class_node = node.each_ancestor(:class).first
          return if node.receiver || class_node.nil?

          node.arguments.select(&:sym_type?).each do |filter|
            add_offense(filter, message: format(MSG, name: filter.value)) if setter_filter?(class_node, filter)
          end
        end

        private

        def setter_filter?(class_node, filter)
          definition = method_definition(class_node, filter.value)
          !definition.nil? && setter?(definition)
        end

        def method_definition(class_node, name)
          class_node.each_descendant(:def).find do |definition|
            definition.method?(name) && definition.each_ancestor(:class).first.equal?(class_node)
          end
        end

        def setter?(definition)
          body = definition.body
          return false unless body && instance_variable_assignment?(body)

          body.children.last.each_node(:send, :csend).none? { |call| GUARD_METHODS.include?(call.method_name) }
        end

        def instance_variable_assignment?(body)
          body.ivasgn_type? || (body.or_asgn_type? && body.children.first.ivasgn_type?)
        end
      end
    end
  end
end
