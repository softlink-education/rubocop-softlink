# frozen_string_literal: true

module RuboCop
  # Shared RuboCop configuration and custom cops for Softlink Education projects.
  module Softlink
    PROJECT_ROOT = Pathname.new(__dir__).parent.parent.expand_path.freeze
    CONFIG_DEFAULT = PROJECT_ROOT.join("config", "default.yml").freeze
  end
end

require_relative "softlink/version"
