# frozen_string_literal: true

require_relative "lib/rubocop/softlink/version"

Gem::Specification.new do |spec|
  spec.name = "rubocop-softlink"
  spec.version = RuboCop::Softlink::VERSION
  spec.authors = ["Softlink Education"]
  spec.summary = "Shared RuboCop configuration and custom cops for Softlink Education Rails projects."
  spec.description = "One RuboCop config every Softlink Rails project inherits, plus the custom Softlink/* cops."
  spec.homepage = "https://github.com/softlink-education/rubocop-softlink"
  spec.license = "Nonstandard"
  spec.required_ruby_version = ">= 3.3"

  # Releases are git tags, never a gem push: block an accidental push to the public index.
  spec.metadata["allowed_push_host"] = "https://rubygems.invalid"
  spec.metadata["rubygems_mfa_required"] = "true"
  spec.metadata["default_lint_roller_plugin"] = "RuboCop::Softlink::Plugin"
  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"

  spec.files = Dir["lib/**/*", "config/**/*", "rubocop.yml", "README.md", "CHANGELOG.md"]
  spec.require_paths = ["lib"]

  # Pessimistic bounds (SSEC-231): a new major of any of these needs a gem release, not a consumer `bundle update`.
  spec.add_dependency "lint_roller", "~> 1.1"
  spec.add_dependency "rubocop", "~> 1.89"
  spec.add_dependency "rubocop-performance", "~> 1.24"
  spec.add_dependency "rubocop-rails", "~> 2.30"
  spec.add_dependency "rubocop-rspec", "~> 3.5"
end
