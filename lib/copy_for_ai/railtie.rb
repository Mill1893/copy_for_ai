# frozen_string_literal: true

require_relative "middleware"

module CopyForAi
  class Railtie < Rails::Railtie
    initializer "copy_for_ai.add_middleware", after: :load_config_initializers do |app|
      # Only add middleware in development environment
      if Rails.env.development?
        # Insert BEFORE DebugExceptions so we can see the error page response
        # that DebugExceptions generates
        begin
          app.middleware.insert_before ActionDispatch::DebugExceptions, CopyForAi::Middleware
        rescue
          # Fallback: insert at the beginning
          app.middleware.insert 0, CopyForAi::Middleware
        end
      end
    end
  end
end
