# frozen_string_literal: true

require_relative "copy_for_ai/version"
require_relative "copy_for_ai/railtie" if defined?(Rails::Railtie)

module CopyForAi
  class Error < StandardError; end
end
