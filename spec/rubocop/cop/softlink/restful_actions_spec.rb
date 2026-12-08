# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Softlink::RestfulActions, :config do
  it "flags a custom public action" do
    expect_offense(<<~RUBY)
      class OrdersController < ApplicationController
        def cancel
            ^^^^^^ `cancel` is a custom action: a custom action is a resource not yet named. Extract a new controller.
        end
      end
    RUBY
  end

  it "allows the seven RESTful actions" do
    expect_no_offenses(<<~RUBY)
      class OrdersController < ApplicationController
        def index; end
        def show; end
        def new; end
        def create; end
        def edit; end
        def update; end
        def destroy; end
      end
    RUBY
  end

  it "ignores methods after private" do
    expect_no_offenses(<<~RUBY)
      class OrdersController < ApplicationController
        def show; end

        private

        def load_order; end
      end
    RUBY
  end

  it "ignores methods after protected" do
    expect_no_offenses(<<~RUBY)
      class OrdersController < ApplicationController
        protected

        def helper; end
      end
    RUBY
  end

  it "flags a method made public again after private" do
    expect_offense(<<~RUBY)
      class OrdersController < ApplicationController
        private

        public

        def cancel; end
            ^^^^^^ `cancel` is a custom action: a custom action is a resource not yet named. Extract a new controller.
      end
    RUBY
  end

  it "ignores initialize, which Ruby makes private itself" do
    expect_no_offenses(<<~RUBY)
      class OrdersController < ApplicationController
        def initialize(service)
          @service = service
        end
      end
    RUBY
  end

  it "ignores methods made private by `private :name`" do
    expect_no_offenses(<<~RUBY)
      class OrdersController < ApplicationController
        def load_order; end
        private :load_order
      end
    RUBY
  end

  it "ignores an inline `private def`" do
    expect_no_offenses(<<~RUBY)
      class OrdersController < ApplicationController
        private def load_order; end
      end
    RUBY
  end

  it "ignores class methods and singleton-class methods" do
    expect_no_offenses(<<~RUBY)
      class OrdersController < ApplicationController
        def self.helper; end

        class << self
          def other; end
        end
      end
    RUBY
  end

  it "ignores methods in modules" do
    expect_no_offenses(<<~RUBY)
      module Helper
        def cancel; end
      end
    RUBY
  end

  context "when running through the default configuration", :isolated_environment do
    include RubocopRunner

    before do
      write_project(
        "app/controllers/orders_controller.rb" => "class OrdersController\n  def cancel; end\nend\n",
        "app/controllers/concerns/cancellable.rb" => "class Cancellable\n  def cancel; end\nend\n",
        "app/controllers/concerns/other_controller.rb" => "class OtherController\n  def cancel; end\nend\n",
        "app/models/order.rb" => "class Order\n  def cancel; end\nend\n"
      )
    end

    it "applies to controllers only, and skips concerns" do
      paths = run_rubocop("Softlink/RestfulActions").map { |offense| offense["path"] }

      expect(paths).to eq(["app/controllers/orders_controller.rb"])
    end
  end
end
