# frozen_string_literal: true

module RuboCop
  module Cop
    module Softlink
      # Flags a public instance method in a controller that is not one of the seven RESTful actions
      # (`index show new create edit update destroy`).
      #
      # A custom action is a resource that has not been named yet: extract a new controller
      # whose RESTful actions express it.
      #
      # Methods that are private or protected are ignored, however they were made so (a `private` section,
      # `private :name`, or an inline `private def`), and so is `initialize`, which Ruby makes private itself.
      # Controller concerns are excluded in `config/default.yml`.
      #
      # @example
      #   # bad
      #   class OrdersController < ApplicationController
      #     def cancel
      #     end
      #   end
      #
      #   # good
      #   class Orders::CancellationsController < ApplicationController
      #     def create
      #     end
      #   end
      #
      #   # good
      #   class OrdersController < ApplicationController
      #     def show
      #     end
      #
      #     private
      #
      #     def load_order
      #     end
      #   end
      class RestfulActions < Base
        include VisibilityHelp

        MSG = "`%<name>s` is a custom action: a custom action is a resource not yet named. Extract a new controller."
        RESTFUL_ACTIONS = %i[index show new create edit update destroy].freeze
        # Ruby makes these private on its own, whatever the visibility section says.
        IMPLICITLY_PRIVATE = %i[initialize initialize_copy initialize_clone initialize_dup respond_to_missing?].freeze

        def on_def(node)
          return unless instance_method_of_class?(node)
          return if RESTFUL_ACTIONS.include?(node.method_name) || IMPLICITLY_PRIVATE.include?(node.method_name)
          return unless node_visibility(node) == :public

          add_offense(node.loc.name, message: format(MSG, name: node.method_name))
        end

        private

        def instance_method_of_class?(node)
          node.each_ancestor(:class, :module, :sclass, :def).first&.class_type? || false
        end
      end
    end
  end
end
