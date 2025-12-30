# frozen_string_literal: true

require_relative "content_injector"

module CopyForAi
  class Middleware
    def initialize(app)
      @app = app
    end

    def call(env)
      status, headers, response = @app.call(env)

      # Only modify error responses (4xx and 5xx) with HTML content
      if error_response?(status) && html_response?(headers)
        body = extract_body(response)

        # Check if this is a Rails debug error page
        if rails_error_page?(body)
          modified_body = ContentInjector.inject(body)
          headers["Content-Length"] = modified_body.bytesize.to_s
          response = [modified_body]
        end
      end

      [status, headers, response]
    end

    private

    def error_response?(status)
      status >= 400 && status < 600
    end

    def html_response?(headers)
      content_type = headers["Content-Type"] || headers["content-type"] || ""
      content_type.include?("text/html")
    end

    def extract_body(response)
      body = +""
      response.each { |part| body << part }
      response.close if response.respond_to?(:close)
      body
    end

    def rails_error_page?(body)
      # Check for Rails debug error page markers - be more flexible
      # Rails 7+ uses different markers than older versions
      has_trace_links = body.include?("Application Trace") ||
                        body.include?("Framework Trace") ||
                        body.include?("Full Trace") ||
                        body.include?("Full trace")

      has_error_markers = body.include?("Rails.root:") ||
                          body.include?("ActionController::RoutingError") ||
                          body.include?("id=\"container\"") ||
                          body.include?("id=\"traces\"")

      has_trace_links && has_error_markers
    end
  end
end
