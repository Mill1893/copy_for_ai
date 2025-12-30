# frozen_string_literal: true

module CopyForAi
  class ContentInjector
    BUTTON_AND_SCRIPT = <<~HTML
      <style>
        .copy-for-ai-btn {
          background: none;
          color: #CC0000;
          padding: 0;
          cursor: pointer;
          border: none;
          font-family: inherit;
          font-size: inherit;
          text-decoration: underline;
          display: inline;
          transition: color 0.15s ease;
        }
        .copy-for-ai-btn:hover {
          color: #990000;
        }
        .copy-for-ai-btn.copied {
          color: #00AA00;
        }
        .copy-for-ai-floating {
          position: fixed;
          top: 10px;
          right: 10px;
          z-index: 99999;
          background: #CC0000;
          color: #fff;
          padding: 8px 16px;
          font-size: 14px;
          border-radius: 4px;
          box-shadow: 0 2px 8px rgba(0,0,0,0.3);
          text-decoration: none;
        }
        .copy-for-ai-floating:hover {
          background: #990000;
        }
        .copy-for-ai-floating.copied {
          background: #00AA00;
          color: #fff;
        }
      </style>
      <script>
        (function() {
          function initCopyForAi() {
            // Create the button
            var btn = document.createElement('button');
            btn.className = 'copy-for-ai-btn';
            btn.textContent = 'Copy for AI';
            btn.title = 'Copy error details as Markdown for AI agents';

            var inserted = false;

            // Strategy 1: Find the trace links and insert after the last one
            var traceLinks = document.querySelectorAll('a');
            var lastTraceLink = null;

            for (var i = 0; i < traceLinks.length; i++) {
              var link = traceLinks[i];
              var text = link.textContent.toLowerCase();
              if (text.includes('application trace') || text.includes('framework trace') || text.includes('full trace')) {
                lastTraceLink = link;
              }
            }

            if (lastTraceLink) {
              // Insert right after the last trace link as a sibling
              var separator = document.createTextNode(' | ');
              lastTraceLink.parentNode.insertBefore(separator, lastTraceLink.nextSibling);
              lastTraceLink.parentNode.insertBefore(btn, separator.nextSibling);
              inserted = true;
            }

            // Strategy 2: Look for header with Rails.root info
            if (!inserted) {
              var allText = document.body.innerText;
              if (allText.includes('Rails.root:')) {
                // Find the element containing Rails.root
                var walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT, null, false);
                while (walker.nextNode()) {
                  if (walker.currentNode.textContent.includes('Rails.root:')) {
                    var parent = walker.currentNode.parentElement;
                    if (parent) {
                      parent.parentElement.insertBefore(btn, parent.nextSibling);
                      inserted = true;
                      break;
                    }
                  }
                }
              }
            }

            // Strategy 3: Insert after h1 or h2
            if (!inserted) {
              var h2 = document.querySelector('h2');
              if (h2 && h2.parentElement) {
                h2.parentElement.insertBefore(btn, h2.nextSibling);
                inserted = true;
              }
            }

            // Strategy 4: Floating button as fallback
            if (!inserted) {
              btn.classList.add('copy-for-ai-floating');
              document.body.appendChild(btn);
            }

            btn.addEventListener('click', function(e) {
              e.preventDefault();
              var markdown = extractErrorAsMarkdown();
              copyToClipboard(markdown, btn);
            });
          }

          function extractErrorAsMarkdown() {
            var lines = [];

            // Extract error type from h1
            var h1 = document.querySelector('h1');
            var errorType = h1 ? h1.textContent.trim() : 'Unknown Error';

            // Extract error message from h2
            var h2 = document.querySelector('h2');
            var errorMessage = h2 ? h2.textContent.trim() : '';

            lines.push('# Rails Error: ' + errorType);
            lines.push('');
            if (errorMessage) {
              lines.push('## Error Message');
              lines.push('');
              lines.push(errorMessage);
              lines.push('');
            }

            // Extract Rails.root info
            var bodyText = document.body.innerText;
            var railsRootMatch = bodyText.match(/Rails\\.root:\\s*([^\\n]+)/);
            if (railsRootMatch) {
              lines.push('**Rails.root:** `' + railsRootMatch[1].trim() + '`');
              lines.push('');
            }

            // Extract source code sections
            var sourceInfo = extractSourceCode();
            if (sourceInfo) {
              lines.push('## Source Code');
              lines.push('');
              if (sourceInfo.file) {
                lines.push('**File:** `' + sourceInfo.file + '`');
              }
              if (sourceInfo.line) {
                lines.push('**Line:** ' + sourceInfo.line);
              }
              lines.push('');
              if (sourceInfo.code) {
                lines.push('```ruby');
                lines.push(sourceInfo.code);
                lines.push('```');
                lines.push('');
              }
            }

            // Extract traces
            var traces = extractAllTraces();
            if (traces.application) {
              lines.push('## Application Trace');
              lines.push('');
              lines.push('```');
              lines.push(traces.application);
              lines.push('```');
              lines.push('');
            }
            if (traces.framework) {
              lines.push('## Framework Trace');
              lines.push('');
              lines.push('```');
              lines.push(traces.framework);
              lines.push('```');
              lines.push('');
            }
            if (traces.full) {
              lines.push('## Full Trace');
              lines.push('');
              lines.push('```');
              lines.push(traces.full);
              lines.push('```');
              lines.push('');
            }

            // Extract Routes section if present (for routing errors)
            var routesSection = extractRoutes();
            if (routesSection) {
              lines.push('## Available Routes');
              lines.push('');
              lines.push('```');
              lines.push(routesSection);
              lines.push('```');
              lines.push('');
            }

            return lines.join('\\n');
          }

          function extractSourceCode() {
            var result = {};

            // Look for source extract divs
            var sourceExtracts = document.querySelectorAll('[id*="source"], [class*="source"], .extract');
            for (var i = 0; i < sourceExtracts.length; i++) {
              var section = sourceExtracts[i];

              // Look for file info
              var headerText = '';
              var headers = section.querySelectorAll('h4, h5, .info, [class*="file"]');
              if (headers.length > 0) {
                headerText = headers[0].textContent.trim();
                var match = headerText.match(/([^:]+\\.rb):?(\\d+)?/);
                if (match) {
                  result.file = match[1].trim();
                  if (match[2]) result.line = match[2];
                }
              }

              // Look for code
              var code = section.querySelector('pre, code, .code');
              if (code) {
                result.code = code.textContent.trim();
                break;
              }
            }

            return (result.code || result.file) ? result : null;
          }

          function extractAllTraces() {
            var traces = {
              application: null,
              framework: null,
              full: null
            };

            // Look for trace divs by ID
            var appTrace = document.querySelector('#Application-Trace, #application-trace, [id*="Application"][id*="Trace"]');
            var frameworkTrace = document.querySelector('#Framework-Trace, #framework-trace, [id*="Framework"][id*="Trace"]');
            var fullTrace = document.querySelector('#Full-Trace, #full-trace, [id*="Full"][id*="Trace"]');

            if (appTrace) {
              var pre = appTrace.querySelector('pre, code');
              if (pre) traces.application = pre.textContent.trim();
            }
            if (frameworkTrace) {
              var pre = frameworkTrace.querySelector('pre, code');
              if (pre) traces.framework = pre.textContent.trim();
            }
            if (fullTrace) {
              var pre = fullTrace.querySelector('pre, code');
              if (pre) traces.full = pre.textContent.trim();
            }

            // Fallback: look for any trace-related content
            if (!traces.application && !traces.framework && !traces.full) {
              var allPres = document.querySelectorAll('pre');
              for (var i = 0; i < allPres.length; i++) {
                var pre = allPres[i];
                var text = pre.textContent;
                // Check if it looks like a stack trace
                if (text.includes(':in `') || text.includes('.rb:')) {
                  if (!traces.full) {
                    traces.full = text.trim();
                  }
                }
              }
            }

            return traces;
          }

          function extractRoutes() {
            // For routing errors, extract available routes
            var routesTable = document.querySelector('table');
            if (routesTable) {
              var rows = routesTable.querySelectorAll('tr');
              if (rows.length > 0) {
                var routeLines = [];
                rows.forEach(function(row) {
                  var cells = row.querySelectorAll('th, td');
                  if (cells.length >= 3) {
                    routeLines.push(
                      (cells[0].textContent.trim().padEnd(10) + ' ') +
                      (cells[1].textContent.trim().padEnd(40) + ' ') +
                      cells[2].textContent.trim()
                    );
                  }
                });
                if (routeLines.length > 1) { // More than just header
                  return routeLines.slice(0, 20).join('\\n') + (rows.length > 20 ? '\\n... and more' : '');
                }
              }
            }
            return null;
          }

          function copyToClipboard(text, btn) {
            if (navigator.clipboard && navigator.clipboard.writeText) {
              navigator.clipboard.writeText(text).then(function() {
                showCopiedFeedback(btn);
              }).catch(function(err) {
                fallbackCopy(text, btn);
              });
            } else {
              fallbackCopy(text, btn);
            }
          }

          function fallbackCopy(text, btn) {
            var textarea = document.createElement('textarea');
            textarea.value = text;
            textarea.style.position = 'fixed';
            textarea.style.left = '-9999px';
            document.body.appendChild(textarea);
            textarea.select();
            try {
              document.execCommand('copy');
              showCopiedFeedback(btn);
            } catch (err) {
              alert('Failed to copy. Error details:\\n\\n' + text.substring(0, 1000));
            }
            document.body.removeChild(textarea);
          }

          function showCopiedFeedback(btn) {
            var originalText = btn.textContent;
            btn.textContent = 'Copied!';
            btn.classList.add('copied');
            setTimeout(function() {
              btn.textContent = originalText;
              btn.classList.remove('copied');
            }, 2000);
          }

          // Initialize when DOM is ready
          if (document.readyState === 'loading') {
            document.addEventListener('DOMContentLoaded', initCopyForAi);
          } else {
            initCopyForAi();
          }
        })();
      </script>
    HTML

    class << self
      def inject(html)
        # Inject before closing </body> tag
        if html.include?("</body>")
          html.sub("</body>", "#{BUTTON_AND_SCRIPT}</body>")
        else
          # If no body tag, append to end
          html + BUTTON_AND_SCRIPT
        end
      end
    end
  end
end
