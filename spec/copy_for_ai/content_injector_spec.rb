# frozen_string_literal: true

require "spec_helper"

RSpec.describe CopyForAi::ContentInjector do
  describe ".inject" do
    context "with a complete HTML document" do
      let(:html) do
        <<~HTML
          <!DOCTYPE html>
          <html>
          <head><title>Error</title></head>
          <body>
            <h1>Error</h1>
          </body>
          </html>
        HTML
      end

      it "injects content before the closing body tag" do
        result = described_class.inject(html)
        expect(result).to include("</style>")
        expect(result).to include("</script>")
        expect(result).to include("</body>")
        expect(result.index("copy-for-ai-btn")).to be < result.index("</body>")
      end

      it "includes the button CSS" do
        result = described_class.inject(html)
        expect(result).to include(".copy-for-ai-btn")
        expect(result).to include("color: #CC0000")
        expect(result).to include("text-decoration: underline")
      end

      it "includes the JavaScript initialization" do
        result = described_class.inject(html)
        expect(result).to include("initCopyForAi")
        expect(result).to include("DOMContentLoaded")
      end

      it "includes clipboard functionality" do
        result = described_class.inject(html)
        expect(result).to include("copyToClipboard")
        expect(result).to include("navigator.clipboard")
        expect(result).to include("fallbackCopy")
      end

      it "includes visual feedback" do
        result = described_class.inject(html)
        expect(result).to include("showCopiedFeedback")
        expect(result).to include("Copied!")
      end
    end

    context "with HTML without body tag" do
      let(:html) { "<h1>Error</h1><p>Something went wrong</p>" }

      it "appends content to the end" do
        result = described_class.inject(html)
        expect(result).to start_with("<h1>Error</h1>")
        expect(result).to include("copy-for-ai-btn")
      end
    end

    context "with the floating button fallback" do
      it "includes floating button styles" do
        html = "<body></body>"
        result = described_class.inject(html)
        expect(result).to include(".copy-for-ai-floating")
        expect(result).to include("position: fixed")
      end
    end

    context "format selector" do
      let(:html) { "<body></body>" }

      it "includes format selector CSS class" do
        result = described_class.inject(html)
        expect(result).to include("copy-for-ai-format-select")
      end

      it "creates format selector dynamically" do
        result = described_class.inject(html)
        expect(result).to include("createElement('select')")
      end

      it "includes TOON format option" do
        result = described_class.inject(html)
        expect(result).to include("value: 'toon'")
        expect(result).to include("label: 'TOON'")
      end

      it "includes Markdown format option" do
        result = described_class.inject(html)
        expect(result).to include("value: 'markdown'")
        expect(result).to include("label: 'MD'")
      end

      it "includes Plaintext format option" do
        result = described_class.inject(html)
        expect(result).to include("value: 'plaintext'")
        expect(result).to include("label: 'TXT'")
      end

      it "sets TOON as default format" do
        result = described_class.inject(html)
        expect(result).to include("|| 'toon'")
      end

      it "persists format selection to localStorage" do
        result = described_class.inject(html)
        expect(result).to include("localStorage.setItem('copyForAiFormat'")
      end
    end

    context "output formatters" do
      let(:html) { "<body></body>" }

      it "includes TOON formatter" do
        result = described_class.inject(html)
        expect(result).to include("formatAsToon")
        expect(result).to include("error_type:")
      end

      it "includes Markdown formatter" do
        result = described_class.inject(html)
        expect(result).to include("formatAsMarkdown")
        expect(result).to include("# Rails Error:")
      end

      it "includes Plaintext formatter" do
        result = described_class.inject(html)
        expect(result).to include("formatAsPlaintext")
        expect(result).to include("RAILS ERROR:")
      end

      it "extracts error data into structured object" do
        result = described_class.inject(html)
        expect(result).to include("extractErrorData")
        expect(result).to include("errorType")
        expect(result).to include("errorMessage")
        expect(result).to include("railsRoot")
        expect(result).to include("traces")
      end
    end
  end
end
