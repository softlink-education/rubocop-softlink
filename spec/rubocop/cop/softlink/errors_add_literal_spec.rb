# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Softlink::ErrorsAddLiteral, :config do
  it "flags a string literal message" do
    expect_offense(<<~RUBY)
      errors.add(:name, "is not valid")
                        ^^^^^^^^^^^^^^ Do not pass a string literal to `errors.add`: use a Symbol or an I18n lookup.
    RUBY
  end

  it "flags an interpolated message" do
    expect_offense(<<~'RUBY')
      errors.add(:name, "is not #{kind}")
                        ^^^^^^^^^^^^^^^^ Do not pass a string literal to `errors.add`: use a Symbol or an I18n lookup.
    RUBY
  end

  it "flags a message on an explicit receiver" do
    expect_offense(<<~RUBY)
      record.errors.add(:base, "bad")
                               ^^^^^ Do not pass a string literal to `errors.add`: use a Symbol or an I18n lookup.
    RUBY
  end

  it "flags the message: keyword" do
    expect_offense(<<~RUBY)
      errors.add(:name, :invalid, message: "is not valid")
                                           ^^^^^^^^^^^^^^ Do not pass a string literal to `errors.add`: use a Symbol or an I18n lookup.
    RUBY
  end

  it "allows a Symbol, I18n.t, t and a variable" do
    expect_no_offenses(<<~RUBY)
      errors.add(:name, :invalid)
      errors.add(:name, I18n.t("errors.invalid"))
      errors.add(:name, t(".invalid"))
      errors.add(:name, message)
      errors.add(:name, :invalid, message: I18n.t("x"))
    RUBY
  end

  it "ignores add on something other than errors" do
    expect_no_offenses(<<~RUBY)
      list.add(:name, "x")
    RUBY
  end
end
