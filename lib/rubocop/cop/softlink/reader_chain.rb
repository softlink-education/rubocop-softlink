# frozen_string_literal: true

module RuboCop
  module Cop
    module Softlink
      # Flags a chain of more than `Max` (default 2) bare readers hanging off one object, such as
      # `order.supplier.contact.email`: the caller reaches through objects it should not know about
      # (the Law of Demeter). Give the nearest object a method, or a `delegate`, so the caller asks one object.
      #
      # A reader is a call with a receiver, no arguments and no block. So query and Enumerable chains
      # (`Order.where(x).order(:id)`, `items.map(&:price).sum`) are not counted. Neither are the core Ruby,
      # Rails and money methods in CORE_METHODS (`class`, `name`, `to_s`, `first`, `present?`,
      # `beginning_of_day` ...), nor any listed in `AllowedMethods`.
      #
      # A chain that starts from a constant or `self` is configuration or the object's own state
      # (`Rails.application.config.x`, `self.class.name`) and is not flagged.
      #
      # The cop cannot know what each call returns, so a harmless chain through a value object can be flagged:
      # add the method to the project's `AllowedMethods` (with a comment saying why) rather than disable the cop.
      #
      # @example Max: 2 (default)
      #   # bad
      #   order.supplier.contact.email
      #   share.budget.fund.code
      #
      #   # good
      #   order.supplier.name
      #   share.fund_code # Share: delegate :code, to: :fund, prefix: true (via budget)
      class ReaderChain < Base
        MSG = "Chain of %<count>d readers reaches through other objects: add a method or `delegate` " \
              "closer to the data (Law of Demeter)."

        CORE_METHODS = %i[
          abs all any? as_json basename beginning_of_day beginning_of_month beginning_of_week blank? bytes camelize
          capitalize ceil cents chars class classify clone compact constantize count currency day demodulize dirname
          downcase dup empty? end_of_day end_of_month end_of_week exists? expand_path extname first flatten floor
          format fractional freeze hash hour html_safe humanize id ids in_time_zone inspect iso8601 itself keys last
          length lines localtime many? max min month name negative? nil? none? one? parameterize pluralize positive?
          pred presence present? realpath reload reverse round safe_constantize sec singularize size sole sort
          squish strip succ sum tableize take tally titleize to_a to_d to_date to_datetime to_f to_h to_i to_json
          to_param to_query to_r to_s to_sym to_time underscore uniq upcase utc values wday where yday year zero?
        ].to_set.freeze

        def on_send(node)
          return if part_of_longer_chain?(node)

          count, root = readers_from(node)
          return if count <= max || configuration_or_self?(origin_of(root))

          add_offense(node, message: format(MSG, count: count))
        end
        alias on_csend on_send

        private

        def max
          cop_config.fetch("Max", 2)
        end

        def part_of_longer_chain?(node)
          parent = node.parent
          reader?(parent) && parent.receiver.equal?(node)
        end

        # Walks down the receivers while each call is a reader. Returns the reader count and the first
        # non-reader underneath (the object the chain starts from).
        def readers_from(node, count = 0)
          return [count, node] unless reader?(node)

          readers_from(node.receiver, count + 1)
        end

        # Steps on down through argument-less core calls (`self.class`, `Rails.application`) to the object the
        # whole expression starts from.
        def origin_of(node)
          node = node.receiver while bare_call?(node)
          node
        end

        def configuration_or_self?(node)
          node.nil? || node.const_type? || node.self_type?
        end

        def bare_call?(node)
          node&.call_type? && node.receiver && node.arguments.empty? && !node.block_node
        end

        def reader?(node)
          bare_call?(node) && !node.operator_method? && !node.setter_method? && !allowed?(node.method_name)
        end

        def allowed?(name)
          CORE_METHODS.include?(name) || Array(cop_config["AllowedMethods"]).include?(name.to_s)
        end
      end
    end
  end
end
