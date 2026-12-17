# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Softlink::StrongParametersInController, :config do
  let(:message) { "Writable attributes belong in the Pundit policy's `permitted_attributes`, not in the controller." }

  def unsafe_message(method)
    "`#{method}` bypasses strong parameters. " \
      "Writable attributes belong in the Pundit policy's `permitted_attributes`."
  end

  context "when pundit is in the target Gemfile.lock" do
    let(:gem_versions) { { "pundit" => "2.5.2" } }

    it "flags params.permit!" do
      expect_offense(<<~RUBY)
        params.permit!
               ^^^^^^^ #{unsafe_message("permit!")}
        params.require(:order).permit!
                               ^^^^^^^ #{unsafe_message("permit!")}
      RUBY
    end

    it "flags params.to_unsafe_h" do
      expect_offense(<<~RUBY)
        params.to_unsafe_h
               ^^^^^^^^^^^ #{unsafe_message("to_unsafe_h")}
      RUBY
    end

    it "flags params.to_unsafe_hash" do
      expect_offense(<<~RUBY)
        params[:order].to_unsafe_hash
                       ^^^^^^^^^^^^^^ #{unsafe_message("to_unsafe_hash")}
      RUBY
    end

    it "ignores the unsafe methods on something that is not params" do
      expect_no_offenses("order_params.to_unsafe_h")
    end

    it "flags params.permit" do
      expect_offense(<<~RUBY)
        params.permit(:name)
               ^^^^^^ #{message}
      RUBY
    end

    it "flags params.require" do
      expect_offense(<<~RUBY)
        params.require(:order)
               ^^^^^^^ #{message}
      RUBY
    end

    it "reports params.require(...).permit(...) once, on permit" do
      expect_offense(<<~RUBY)
        params.require(:order).permit(:name)
                               ^^^^^^ #{message}
      RUBY
    end

    it "flags .permit anywhere on a params chain" do
      expect_offense(<<~RUBY)
        params[:order].permit(:name)
                       ^^^^^^ #{message}
        params.fetch(:order, {}).permit(:name)
                                 ^^^^^^ #{message}
      RUBY
    end

    it "flags params.expect with a hash or an array argument" do
      expect_offense(<<~RUBY)
        params.expect(order: [:name])
               ^^^^^^ #{message}
        params.expect([:name])
               ^^^^^^ #{message}
      RUBY
    end

    it "allows a single-symbol params.expect" do
      expect_no_offenses("params.expect(:id)")
    end

    it "ignores permit on something that is not params" do
      expect_no_offenses("order_params.permit(:name)")
    end

    it "allows permitted_attributes" do
      expect_no_offenses("permitted_attributes(order)")
    end
  end

  context "when pundit is absent from the target Gemfile.lock" do
    let(:gem_versions) { {} }

    it "does not run at all" do
      expect_no_offenses("params.require(:order).permit(:name)")
    end
  end

  context "when running through the default configuration", :isolated_environment do
    include RubocopRunner

    before do
      write_project(
        "app/controllers/orders_controller.rb" => "class OrdersController\n  def x = params.permit(:a)\nend\n",
        "app/models/order.rb" => "class Order\n  def x = params.permit(:a)\nend\n"
      )
    end

    it "is silent without pundit in the project's lockfile" do
      expect(run_rubocop("Softlink/StrongParametersInController")).to be_empty
    end

    it "fires on controllers only, once pundit is in the project's lockfile" do
      write_lockfile("pundit")
      paths = run_rubocop("Softlink/StrongParametersInController").map { |offense| offense["path"] }

      expect(paths).to eq(["app/controllers/orders_controller.rb"])
    end
  end
end
