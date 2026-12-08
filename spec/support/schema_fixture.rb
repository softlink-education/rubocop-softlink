# frozen_string_literal: true

# Helpers for specs that need a `db/schema.rb`. `RuboCop::Rails::SchemaLoader` memoises at module level and
# finds the schema by walking up from `Pathname.pwd`, so it is reset around every example and the schema is
# written into the isolated working directory.
module SchemaFixture
  def write_schema(body)
    FileUtils.mkdir_p("db")
    File.write("db/schema.rb", <<~RUBY)
      ActiveRecord::Schema[7.1].define(version: 2024_01_01_000000) do
      #{body.lines.map { |line| "  #{line}" }.join}
      end
    RUBY
  end
end

RSpec.configure do |config|
  config.include SchemaFixture, :schema
  config.around(:each, :schema) do |example|
    RuboCop::Rails::SchemaLoader.reset!
    example.run
  ensure
    RuboCop::Rails::SchemaLoader.reset!
  end
end
