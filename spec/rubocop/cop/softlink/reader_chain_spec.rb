# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Softlink::ReaderChain, :config do
  def message(count)
    "Chain of #{count} readers reaches through other objects: add a method or `delegate` " \
      "closer to the data (Law of Demeter)."
  end

  it "flags three readers off a local variable" do
    expect_offense(<<~RUBY)
      order = Order.last
      order.supplier.contact.email
      ^^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{message(3)}
    RUBY
  end

  it "does not count Pathname navigation" do
    expect_no_offenses("Pathname.new(dir).dirname.basename.expand_path.realpath")
  end

  it "flags once per chain, counting every reader" do
    expect_offense(<<~RUBY)
      @line.order_line.order.supplier.code
      ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{message(4)}
    RUBY
  end

  it "treats a receiverless method call as the starting object, like a variable" do
    expect_offense(<<~RUBY)
      order.supplier.contact.email
      ^^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{message(3)}
    RUBY
  end

  it "flags the safe-navigation form" do
    expect_offense(<<~RUBY)
      order&.supplier&.contact&.email
      ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{message(3)}
    RUBY
  end

  it "flags the chain beneath a call that takes arguments or a block" do
    expect_offense(<<~RUBY)
      share.budget.fund.code.then { |code| code }
      ^^^^^^^^^^^^^^^^^^^^^^ #{message(3)}
    RUBY
  end

  it "allows two readers" do
    expect_no_offenses("order.supplier.name\nline.budget.fund")
  end

  it "does not count calls with arguments or blocks" do
    expect_no_offenses(<<~RUBY)
      Order.where(open: true).order(:id).limit(10)
      items.map(&:price).compact.sum
      order.lines.select { |line| line.open? }.first
      @line.requester_loans.pending.where.not(copy_id: ids)
    RUBY
  end

  it "does not count core methods" do
    expect_no_offenses(<<~RUBY)
      order.created_at.in_time_zone.beginning_of_day.utc.iso8601
      order.supplier.name.to_s.strip
      self_object.records.sole.title
    RUBY
  end

  it "does not flag a chain that starts from a constant or self" do
    expect_no_offenses(<<~RUBY)
      Rails.application.config.oliver.host
      self.class.parent.thing.other
    RUBY
  end

  it "does not count operators or setters" do
    expect_no_offenses(<<~RUBY)
      order.supplier.total + order.lines.size
      order.supplier.contact = other
    RUBY
  end

  context "with AllowedMethods" do
    let(:cop_config) { { "AllowedMethods" => ["oliver"] } }

    it "does not count an allowed method" do
      expect_no_offenses("@receipt.corp.oliver.labels")
    end
  end

  context "with Max: 3" do
    let(:cop_config) { { "Max" => 3 } }

    it "allows three readers and flags four" do
      expect_offense(<<~RUBY)
        order.supplier.contact.email
        line.order.supplier.contact.email
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{message(4)}
      RUBY
    end
  end
end
