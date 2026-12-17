# frozen_string_literal: true

module RuboCop
  module Cop
    module Softlink
      # Flags a `belongs_to` whose foreign key has no index in `db/schema.rb`.
      #
      # An index counts when its first column is the foreign key (a `foreign_key:` option is honoured).
      # A polymorphic association is checked as the pair `[foreign_key, type]`: an index leading with the
      # foreign key counts, and so does one whose first two columns are that pair in either order (Rails
      # generates `[type, foreign_key]` for `t.references ..., polymorphic: true`).
      #
      # The cop is silent when there is no `db/schema.rb` (projects on `structure.sql` get no checking),
      # when the table is not in the schema, when the foreign-key column is not in the table (an STI subclass,
      # a custom `self.table_name`, a class that is not Active Record), or when an expression index mentions
      # the foreign key.
      #
      # @example
      #   # bad - schema has no index starting with author_id
      #   class Post < ApplicationRecord
      #     belongs_to :author
      #   end
      #
      #   # good - schema has `t.index ["author_id"]`
      #   class Post < ApplicationRecord
      #     belongs_to :author
      #   end
      class BelongsToWithoutIndex < Base
        include ActiveRecordHelper

        MSG = "`belongs_to :%<name>s` has no index on `%<table>s` leading with `%<column>s` in db/schema.rb."
        RESTRICT_ON_SEND = %i[belongs_to].freeze

        def on_send(node)
          return unless schema && node.receiver.nil? && node.first_argument&.type?(:sym, :str)

          class_node = enclosing_class(node)
          table = class_node && schema.table_by(name: table_name(class_node))
          check(node, table) if table
        end

        private

        def check(node, table)
          column = foreign_key_column(node)
          return unless column && table.with_column?(name: column)
          return if indexed?(table, column, node)

          add_offense(node, message: format(MSG, name: node.first_argument.value, table: table.name, column: column))
        end

        def enclosing_class(node)
          owner = node.each_ancestor(:class, :module, :sclass, :def).first
          owner if owner&.class_type?
        end

        def foreign_key_column(node)
          option = foreign_key_option(node)
          return "#{node.first_argument.value}_id" unless option
          return option.value.to_s if option.type?(:sym, :str)

          nil
        end

        def foreign_key_option(node)
          options = node.last_argument
          return unless options.hash_type?

          options.pairs.find { |pair| pair.key.sym_type? && pair.key.value == :foreign_key }&.value
        end

        def indexed?(table, column, node)
          type_column = "#{node.first_argument.value}_type" if polymorphic?(node)

          indices(table).any? { |index| covers?(index, column, type_column) }
        end

        def covers?(index, column, type_column)
          lead = index.columns.first(2)
          lead.first == column || expression_mentions?(index, column) ||
            (!type_column.nil? && lead.to_set == Set[column, type_column])
        end

        def indices(table)
          table.indices + schema.add_indices_by(table_name: table.name)
        end

        def expression_mentions?(index, column)
          index.expression.to_s.match?(/\b#{Regexp.escape(column)}\b/)
        end
      end
    end
  end
end
