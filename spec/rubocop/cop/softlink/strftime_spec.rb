# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Softlink::Strftime, :config do
  it "flags strftime" do
    expect_offense(<<~RUBY)
      Time.now.strftime("%Y")
               ^^^^^^^^ Use `I18n.l` for dates a person reads; a machine format (filename, wire format) belongs in a project `Exclude`.
    RUBY
  end

  it "flags the safe-navigation form" do
    expect_offense(<<~RUBY)
      time&.strftime("%Y")
            ^^^^^^^^ Use `I18n.l` for dates a person reads; a machine format (filename, wire format) belongs in a project `Exclude`.
    RUBY
  end

  it "allows I18n.l" do
    expect_no_offenses(<<~RUBY)
      I18n.l(Time.now, format: :short)
    RUBY
  end
end
