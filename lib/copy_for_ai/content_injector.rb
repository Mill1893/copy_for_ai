# frozen_string_literal: true

module CopyForAi
  class ContentInjector
    BUTTON_AND_SCRIPT = <<~HTML
      <style>
        .copy-for-ai-container {
          display: inline;
        }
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
        .copy-for-ai-format-select {
          background: #333;
          color: #CC0000;
          border: 1px solid #555;
          border-radius: 3px;
          padding: 1px 4px;
          font-size: 11px;
          font-family: inherit;
          cursor: pointer;
          margin-left: 4px;
          vertical-align: baseline;
        }
        .copy-for-ai-format-select:hover {
          border-color: #CC0000;
        }
        .copy-for-ai-format-select:focus {
          outline: none;
          border-color: #CC0000;
        }
        .copy-for-ai-floating {
          position: fixed;
          top: 10px;
          right: 10px;
          z-index: 99999;
          background: #222;
          padding: 8px 12px;
          border-radius: 4px;
          box-shadow: 0 2px 8px rgba(0,0,0,0.3);
        }
        .copy-for-ai-floating .copy-for-ai-btn {
          background: #CC0000;
          color: #fff;
          padding: 4px 12px;
          border-radius: 3px;
          text-decoration: none;
        }
        .copy-for-ai-floating .copy-for-ai-btn:hover {
          background: #990000;
          color: #fff;
        }
        .copy-for-ai-floating .copy-for-ai-btn.copied {
          background: #00AA00;
        }
        .copy-for-ai-floating .copy-for-ai-format-select {
          background: #444;
          margin-left: 8px;
        }
      </style>
      <script>
        (function() {
          var currentFormat = localStorage.getItem('copyForAiFormat') || 'toon';

          function initCopyForAi() {
            // Create container
            var container = document.createElement('span');
            container.className = 'copy-for-ai-container';

            // Create the button
            var btn = document.createElement('button');
            btn.className = 'copy-for-ai-btn';
            btn.textContent = 'Copy for AI';
            btn.title = 'Copy error details for AI agents';

            // Create format selector
            var select = document.createElement('select');
            select.className = 'copy-for-ai-format-select';
            select.title = 'Select output format';

            var formats = [
              { value: 'toon', label: 'TOON' },
              { value: 'markdown', label: 'MD' },
              { value: 'plaintext', label: 'TXT' }
            ];

            formats.forEach(function(fmt) {
              var option = document.createElement('option');
              option.value = fmt.value;
              option.textContent = fmt.label;
              if (fmt.value === currentFormat) {
                option.selected = true;
              }
              select.appendChild(option);
            });

            select.addEventListener('change', function() {
              currentFormat = select.value;
              localStorage.setItem('copyForAiFormat', currentFormat);
            });

            container.appendChild(btn);
            container.appendChild(select);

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
              var separator = document.createTextNode(' | ');
              lastTraceLink.parentNode.insertBefore(separator, lastTraceLink.nextSibling);
              lastTraceLink.parentNode.insertBefore(container, separator.nextSibling);
              inserted = true;
            }

            // Strategy 2: Look for header with Rails.root info
            if (!inserted) {
              var allText = document.body.innerText;
              if (allText.includes('Rails.root:')) {
                var walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT, null, false);
                while (walker.nextNode()) {
                  if (walker.currentNode.textContent.includes('Rails.root:')) {
                    var parent = walker.currentNode.parentElement;
                    if (parent) {
                      parent.parentElement.insertBefore(container, parent.nextSibling);
                      inserted = true;
                      break;
                    }
                  }
                }
              }
            }

            // Strategy 3: Insert after h2
            if (!inserted) {
              var h2 = document.querySelector('h2');
              if (h2 && h2.parentElement) {
                h2.parentElement.insertBefore(container, h2.nextSibling);
                inserted = true;
              }
            }

            // Strategy 4: Floating container as fallback
            if (!inserted) {
              container.classList.add('copy-for-ai-floating');
              document.body.appendChild(container);
            }

            btn.addEventListener('click', function(e) {
              e.preventDefault();
              var errorData = extractErrorData();
              var output;

              switch (currentFormat) {
                case 'toon':
                  output = formatAsToon(errorData);
                  break;
                case 'markdown':
                  output = formatAsMarkdown(errorData);
                  break;
                case 'plaintext':
                  output = formatAsPlaintext(errorData);
                  break;
                default:
                  output = formatAsToon(errorData);
              }

              copyToClipboard(output, btn);
            });
          }

          function extractErrorData() {
            var data = {
              errorType: '',
              errorMessage: '',
              railsRoot: '',
              source: null,
              traces: { application: null, framework: null, full: null },
              routes: null
            };

            // Extract error type from h1
            var h1 = document.querySelector('h1');
            data.errorType = h1 ? h1.textContent.trim() : 'Unknown Error';

            // Extract error message from h2
            var h2 = document.querySelector('h2');
            data.errorMessage = h2 ? h2.textContent.trim() : '';

            // Extract Rails.root info
            var bodyText = document.body.innerText;
            var railsRootMatch = bodyText.match(/Rails\\.root:\\s*([^\\n]+)/);
            if (railsRootMatch) {
              data.railsRoot = railsRootMatch[1].trim();
            }

            // Extract source code
            data.source = extractSourceCode();

            // Extract traces
            data.traces = extractAllTraces();

            // Extract routes
            data.routes = extractRoutes();

            return data;
          }

          // ===== TOON FORMAT =====
          function formatAsToon(data) {
            var lines = [];

            // Error info as simple key-value pairs
            lines.push('error_type: ' + data.errorType);
            if (data.errorMessage) {
              lines.push('error_message: ' + escapeForToon(data.errorMessage));
            }
            if (data.railsRoot) {
              lines.push('rails_root: ' + data.railsRoot);
            }

            // Source code
            if (data.source) {
              lines.push('');
              lines.push('source:');
              if (data.source.file) {
                lines.push('  file: ' + data.source.file);
              }
              if (data.source.line) {
                lines.push('  line: ' + data.source.line);
              }
              if (data.source.code) {
                lines.push('  code: |');
                data.source.code.split('\\n').forEach(function(codeLine) {
                  lines.push('    ' + codeLine);
                });
              }
            }

            // Traces - use compact array notation
            if (data.traces.application) {
              lines.push('');
              lines.push('application_trace:');
              formatTraceForToon(data.traces.application).forEach(function(t) {
                lines.push('  ' + t);
              });
            }
            if (data.traces.framework) {
              lines.push('');
              lines.push('framework_trace:');
              formatTraceForToon(data.traces.framework).forEach(function(t) {
                lines.push('  ' + t);
              });
            }
            if (data.traces.full) {
              lines.push('');
              lines.push('full_trace:');
              formatTraceForToon(data.traces.full).forEach(function(t) {
                lines.push('  ' + t);
              });
            }

            // Routes
            if (data.routes) {
              lines.push('');
              lines.push('available_routes:');
              data.routes.split('\\n').slice(0, 15).forEach(function(route) {
                lines.push('  ' + route.trim());
              });
            }

            return lines.join('\\n');
          }

          function formatTraceForToon(trace) {
            if (!trace) return [];
            return trace.split('\\n').slice(0, 25).map(function(line) {
              return line.trim();
            }).filter(function(line) {
              return line.length > 0;
            });
          }

          function escapeForToon(str) {
            // If string contains special chars, wrap in quotes
            if (str.includes('\\n') || str.includes(':') || str.includes('"')) {
              return '"' + str.replace(/"/g, '\\\\"').replace(/\\n/g, ' ') + '"';
            }
            return str;
          }

          // ===== MARKDOWN FORMAT =====
          function formatAsMarkdown(data) {
            var lines = [];

            lines.push('# Rails Error: ' + data.errorType);
            lines.push('');

            if (data.errorMessage) {
              lines.push('## Error Message');
              lines.push('');
              lines.push(data.errorMessage);
              lines.push('');
            }

            if (data.railsRoot) {
              lines.push('**Rails.root:** `' + data.railsRoot + '`');
              lines.push('');
            }

            if (data.source) {
              lines.push('## Source Code');
              lines.push('');
              if (data.source.file) {
                lines.push('**File:** `' + data.source.file + '`');
              }
              if (data.source.line) {
                lines.push('**Line:** ' + data.source.line);
              }
              lines.push('');
              if (data.source.code) {
                lines.push('```ruby');
                lines.push(data.source.code);
                lines.push('```');
                lines.push('');
              }
            }

            if (data.traces.application) {
              lines.push('## Application Trace');
              lines.push('');
              lines.push('```');
              lines.push(data.traces.application);
              lines.push('```');
              lines.push('');
            }

            if (data.traces.framework) {
              lines.push('## Framework Trace');
              lines.push('');
              lines.push('```');
              lines.push(data.traces.framework);
              lines.push('```');
              lines.push('');
            }

            if (data.traces.full) {
              lines.push('## Full Trace');
              lines.push('');
              lines.push('```');
              lines.push(data.traces.full);
              lines.push('```');
              lines.push('');
            }

            if (data.routes) {
              lines.push('## Available Routes');
              lines.push('');
              lines.push('```');
              lines.push(data.routes);
              lines.push('```');
              lines.push('');
            }

            return lines.join('\\n');
          }

          // ===== PLAINTEXT FORMAT =====
          function formatAsPlaintext(data) {
            var lines = [];

            lines.push('RAILS ERROR: ' + data.errorType);
            lines.push('='.repeat(50));
            lines.push('');

            if (data.errorMessage) {
              lines.push('ERROR MESSAGE:');
              lines.push(data.errorMessage);
              lines.push('');
            }

            if (data.railsRoot) {
              lines.push('RAILS ROOT: ' + data.railsRoot);
              lines.push('');
            }

            if (data.source) {
              lines.push('SOURCE CODE:');
              if (data.source.file) {
                lines.push('File: ' + data.source.file);
              }
              if (data.source.line) {
                lines.push('Line: ' + data.source.line);
              }
              if (data.source.code) {
                lines.push('');
                lines.push(data.source.code);
              }
              lines.push('');
            }

            if (data.traces.application) {
              lines.push('APPLICATION TRACE:');
              lines.push('-'.repeat(30));
              lines.push(data.traces.application);
              lines.push('');
            }

            if (data.traces.framework) {
              lines.push('FRAMEWORK TRACE:');
              lines.push('-'.repeat(30));
              lines.push(data.traces.framework);
              lines.push('');
            }

            if (data.traces.full) {
              lines.push('FULL TRACE:');
              lines.push('-'.repeat(30));
              lines.push(data.traces.full);
              lines.push('');
            }

            if (data.routes) {
              lines.push('AVAILABLE ROUTES:');
              lines.push('-'.repeat(30));
              lines.push(data.routes);
              lines.push('');
            }

            return lines.join('\\n');
          }

          // ===== HELPER FUNCTIONS =====
          function extractSourceCode() {
            var result = {};

            var sourceExtracts = document.querySelectorAll('[id*="source"], [class*="source"], .extract');
            for (var i = 0; i < sourceExtracts.length; i++) {
              var section = sourceExtracts[i];

              var headers = section.querySelectorAll('h4, h5, .info, [class*="file"]');
              if (headers.length > 0) {
                var headerText = headers[0].textContent.trim();
                var match = headerText.match(/([^:]+\\.rb):?(\\d+)?/);
                if (match) {
                  result.file = match[1].trim();
                  if (match[2]) result.line = match[2];
                }
              }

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

            if (!traces.application && !traces.framework && !traces.full) {
              var allPres = document.querySelectorAll('pre');
              for (var i = 0; i < allPres.length; i++) {
                var pre = allPres[i];
                var text = pre.textContent;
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
                if (routeLines.length > 1) {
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
