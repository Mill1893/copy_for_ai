# frozen_string_literal: true

require "spec_helper"

RSpec.describe CopyForAi::Middleware do
  let(:app) { ->(env) { [status, headers, [body]] } }
  let(:middleware) { described_class.new(app) }
  let(:env) { {} }

  describe "#call" do
    context "when response is a successful HTML page" do
      let(:status) { 200 }
      let(:headers) { { "Content-Type" => "text/html" } }
      let(:body) { "<html><body>Hello</body></html>" }

      it "does not modify the response" do
        _status, _headers, response = middleware.call(env)
        expect(response.first).to eq(body)
      end
    end

    context "when response is a non-HTML error" do
      let(:status) { 500 }
      let(:headers) { { "Content-Type" => "application/json" } }
      let(:body) { '{"error": "Internal Server Error"}' }

      it "does not modify the response" do
        _status, _headers, response = middleware.call(env)
        expect(response.first).to eq(body)
      end
    end

    context "when response is a Rails error page" do
      let(:status) { 404 }
      let(:headers) { { "Content-Type" => "text/html; charset=utf-8" } }
      let(:body) do
        <<~HTML
          <!DOCTYPE html>
          <html>
          <head><title>Routing Error</title></head>
          <body>
            <h1>Routing Error</h1>
            <h2>No route matches [GET] "/test"</h2>
            <p>Rails.root: /app</p>
            <p>
              <a href="#" id="Application-Trace">Application Trace</a> |
              <a href="#" id="Framework-Trace">Framework Trace</a> |
              <a href="#" id="Full-Trace">Full Trace</a>
            </p>
          </body>
          </html>
        HTML
      end

      it "injects the Copy for AI button" do
        _status, _headers, response = middleware.call(env)
        expect(response.first).to include("copy-for-ai-btn")
        expect(response.first).to include("Copy for AI")
      end

      it "includes the JavaScript for copying" do
        _status, _headers, response = middleware.call(env)
        expect(response.first).to include("navigator.clipboard")
        expect(response.first).to include("extractErrorAsMarkdown")
      end

      it "includes the CSS styles" do
        _status, _headers, response = middleware.call(env)
        expect(response.first).to include(".copy-for-ai-btn")
      end

      it "updates the Content-Length header" do
        _status, headers, _response = middleware.call(env)
        expect(headers["Content-Length"].to_i).to be > body.bytesize
      end
    end

    context "when response is an HTML error but not a Rails debug page" do
      let(:status) { 500 }
      let(:headers) { { "Content-Type" => "text/html" } }
      let(:body) { "<html><body><h1>500 Internal Server Error</h1></body></html>" }

      it "does not modify the response" do
        _status, _headers, response = middleware.call(env)
        expect(response.first).to eq(body)
        expect(response.first).not_to include("copy-for-ai-btn")
      end
    end
  end

  describe "error page detection" do
    let(:status) { 500 }
    let(:headers) { { "Content-Type" => "text/html" } }

    context "with Application Trace marker" do
      let(:body) { "<html><body>Rails.root: /app<br>Application Trace</body></html>" }

      it "detects as Rails error page" do
        _status, _headers, response = middleware.call(env)
        expect(response.first).to include("copy-for-ai-btn")
      end
    end

    context "with Framework Trace marker" do
      let(:body) { "<html><body>Rails.root: /app<br>Framework Trace</body></html>" }

      it "detects as Rails error page" do
        _status, _headers, response = middleware.call(env)
        expect(response.first).to include("copy-for-ai-btn")
      end
    end

    context "with Full Trace marker" do
      let(:body) { "<html><body>Rails.root: /app<br>Full Trace</body></html>" }

      it "detects as Rails error page" do
        _status, _headers, response = middleware.call(env)
        expect(response.first).to include("copy-for-ai-btn")
      end
    end

    context "with id=container marker" do
      let(:body) { '<html><body id="container">Application Trace</body></html>' }

      it "detects as Rails error page" do
        _status, _headers, response = middleware.call(env)
        expect(response.first).to include("copy-for-ai-btn")
      end
    end
  end
end
