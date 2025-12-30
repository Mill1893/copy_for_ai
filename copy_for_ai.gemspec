# frozen_string_literal: true

require_relative "lib/copy_for_ai/version"

Gem::Specification.new do |spec|
  spec.name = "copy_for_ai"
  spec.version = CopyForAi::VERSION
  spec.authors = ["Andrew Miller"]
  spec.email = ["andrew@example.com"]

  spec.summary = "Copy Rails error messages in AI-friendly format"
  spec.description = "A Rails gem that adds a 'Copy for AI' button to development error pages, " \
                     "allowing you to copy error details as formatted Markdown for easy consumption by AI agents."
  spec.homepage = "https://github.com/andrewmiller/copy_for_ai"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 2.7.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"

  spec.files = Dir.chdir(__dir__) do
    Dir["{lib}/**/*", "LICENSE.txt", "README.md", "CHANGELOG.md"].reject { |f| File.directory?(f) }
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  # Tested with Rails 7.0+ and 8.0+
  spec.add_dependency "railties", ">= 7.0"
  spec.add_dependency "actionpack", ">= 7.0"
end
