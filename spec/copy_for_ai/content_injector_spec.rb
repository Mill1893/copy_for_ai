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
        # The injected content should come before </body>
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

      it "includes markdown extraction functions" do
        result = described_class.inject(html)
        expect(result).to include("extractErrorAsMarkdown")
        expect(result).to include("extractSourceCode")
        expect(result).to include("extractAllTraces")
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
  end
end
