# frozen_string_literal: true

module RuboCop
  module Cop
    module Softlink
      # Flags `errors.add(attribute, "string")` and `errors.add(attribute, "interpolated #{string}")`, that is,
      # a message given as a string literal, and the `message: "literal"` keyword passed to `errors.add`.
      #
      # Error messages are user-facing text and belong in the locale files. A Symbol, `I18n.t(...)`, `t(...)`
      # or a variable is fine.
      #
      # @example
      #   # bad
      #   errors.add(:name, "is not valid")
      #   errors.add(:name, "is not #{kind}")
      #   errors.add(:name, :invalid, message: "is not valid")
      #
      #   # good
      #   errors.add(:name, :invalid)
      #   errors.add(:name, I18n.t("errors.name.invalid"))
      #   errors.add(:name, message)
      class ErrorsAddLiteral < Base
        MSG = "Do not pass a string literal to `errors.add`: use a Symbol or an I18n lookup."
        RESTRICT_ON_SEND = %i[add].freeze

        # @!method errors_add?(node)
        def_node_matcher :errors_add?, <<~PATTERN
          (send (send _ :errors) :add ...)
        PATTERN

        def on_send(node)
          return unless errors_add?(node)

          literal_messages(node).each { |message| add_offense(message) }
        end

        private

        def literal_messages(node)
          [node.arguments[1], message_option(node)].compact.select { |argument| argument.type?(:str, :dstr) }
        end

        def message_option(node)
          options = node.last_argument
          return unless options&.hash_type?

          options.pairs.find { |pair| pair.key.sym_type? && pair.key.value == :message }&.value
        end
      end
    end
  end
end
