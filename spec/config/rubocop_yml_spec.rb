# frozen_string_literal: true

# These specs run a real RuboCop, through a real RuboCop::ConfigLoader reading the gem's rubocop.yml via
# `inherit_gem`, over source written into an isolated project directory.
RSpec.describe "rubocop.yml", :isolated_environment do
  include RubocopRunner

  let(:reversed_class) do
    <<~RUBY
      class Reversed < ApplicationRecord
        private

        def hidden; end

        private_class_method def self.build; end

        delegate :private_thing, to: :other

        attr_reader :secret

        protected

        def guarded; end

        attr_reader :guard

        public

        def visible; end

        def initialize; end

        def self.create; end

        delegate :public_thing, to: :other

        attr_reader :name

        before_save :tidy

        scope :recent, -> { all }

        validates :name, presence: true

        has_many :things

        LIMIT = 1

        include Comparable
      end
    RUBY
  end

  let(:categories_in_reverse_order) do
    %w[
      private_methods private_class_methods private_delegate private_attribute_macros protected_methods
      protected_attribute_macros public_methods initializer public_class_methods public_delegate
      public_attribute_macros callbacks scopes macros association constants module_inclusion
    ]
  end

  describe "Layout/ClassStructure" do
    def categories_flagged
      offenses_for("Layout/ClassStructure", "app/models/reversed.rb").map do |offense|
        offense["message"][/`(\w+)` is supposed/, 1]
      end
    end

    before { write_project("app/models/reversed.rb" => reversed_class) }

    it "flags every category of a fully reversed class (no dead config entry)" do
      expect(categories_flagged).to match_array(categories_in_reverse_order.drop(1))
    end

    it "recognises the first, unflaggable category by naming it as the one that must come later" do
      messages = offenses_for("Layout/ClassStructure", "app/models/reversed.rb").map { |o| o["message"] }

      expect(messages).to all(include("before `private_methods`"))
    end

    it "puts validations before scopes and callbacks, and callbacks before public attribute macros" do
      write_project("app/models/ok.rb" => <<~RUBY)
        class Ok < ApplicationRecord
          include Comparable
          LIMIT = 1
          has_many :things
          validates :name, presence: true
          scope :recent, -> { all }
          before_save :tidy
          attr_reader :name
          delegate :thing, to: :other
          def self.create; end
          def initialize; end
          def visible; end
          protected
          attr_reader :guard
          def guarded; end
          private
          attr_reader :secret
          delegate :private_thing, to: :other
          private_class_method def self.build; end
          def hidden; end
        end
      RUBY

      expect(offenses_for("Layout/ClassStructure", "app/models/ok.rb")).to be_empty
    end
  end

  describe "Style/ConditionalAssignment" do
    before do
      write_project("app/models/cond.rb" => <<~RUBY)
        class Cond
          def multi_line_if(flag)
            a = if flag
                  1
                else
                  2
                end
            a
          end

          def multi_line_case(flag)
            a = case flag
                when true then 1
                else 2
                end
            a
          end

          def ternary(flag)
            a = flag ? 1 : 2
            a
          end
        end
      RUBY
    end

    it "flags a multi-line `a = if` and `a = case`, and leaves the ternary alone" do
      lines = offenses_for("Style/ConditionalAssignment", "app/models/cond.rb").map { |o| o["location"]["line"] }

      expect(lines).to eq([3, 12])
    end
  end

  describe "a method returning a multi-line Hash literal" do
    before do
      write_project("app/models/hashy.rb" => <<~RUBY)
        class Hashy
          def payload
            {
              name: "x",
              kind: "y",
              size: 1,
              colour: "z",
              extra: nil
            }
          end
        end
      RUBY
    end

    it "is not flagged by Metrics/MethodLength" do
      expect(offenses_for("Metrics/MethodLength", "app/models/hashy.rb")).to be_empty
    end

    it "does flag a plain method that is too long (the cop is live)" do
      write_project("app/models/live.rb" => <<~RUBY)
        class Live
          def long
            a = 1
            b = 2
            c = 3
            d = 4
            e = 5
            [a, b, c, d, e]
          end
        end
      RUBY

      expect(offenses_for("Metrics/MethodLength", "app/models/live.rb").size).to eq(1)
    end
  end

  # Wrapping is a judgement left to the author (grouping related options reads better than one long line),
  # so Layout/RedundantLineBreak stays off. What is enforced is how a wrapped call is indented.
  describe "wrapped arguments" do
    before do
      write_project("app/models/wrapped.rb" => <<~RUBY)
        class Wrapped < ApplicationRecord
          enum :status, STATUSES.index_by(&:itself),
            validate: true, scopes: false,
            prefix: :status

          has_many :items, -> { order(:position) }, class_name: "Item", inverse_of: :wrapped,
                                                    dependent: nil
        end
      RUBY
    end

    it "accepts a fixed two-space indent and flags arguments aligned under the first one" do
      lines = offenses_for("Layout/ArgumentAlignment", "app/models/wrapped.rb").map { |o| o["location"]["line"] }

      expect(lines).to eq([7])
    end

    # `--only` would force the cop on, so read the resolved configuration instead.
    it "leaves Layout/RedundantLineBreak off, so a call that fits on one line may still be wrapped" do
      config = RuboCop::ConfigStore.new.for_dir(".")

      expect(config.for_cop("Layout/RedundantLineBreak")["Enabled"]).to be(false)
    end
  end

  describe "Style/DisableCopsWithinSourceCodeDirective" do
    it "flags an inline rubocop:disable comment" do
      write_project("app/models/disabled.rb" => "x = 1 # rubocop:disable Layout/LineLength\n")

      expect(offenses_for("Style/DisableCopsWithinSourceCodeDirective", "app/models/disabled.rb").size).to eq(1)
    end
  end

  describe "loading" do
    it "prints no configuration warnings and loads the plugin cops" do
      write_project("app/models/ok.rb" => "# frozen_string_literal: true\n\nx = 1\n")
      run_rubocop("Softlink/Strftime", "Rails/Date", "Performance/Count", "RSpec/DescribeClass")

      expect(rubocop_stderr).not_to match(/warning|obsolete|unsupported|unrecognized|not found/i)
    end

    it "enables new cops, so RuboCop prints no 'not configured' notice" do
      write_project("app/models/ok.rb" => "x = 1\n")
      run_rubocop("Softlink/Strftime")

      expect(rubocop_stderr).not_to match(/not configured/i)
    end
  end
end
