# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.2.0] - 2024-12-29

### Added
- **Format selector**: Choose between TOON, Markdown, or Plaintext output formats
- **TOON format** (default): Token-efficient format optimized for LLM consumption
  - Based on [TOON specification](https://github.com/toon-format/toon)
  - Reduces token usage compared to Markdown
- **Markdown format**: Rich formatting with headers and code blocks
- **Plaintext format**: Simple text output for maximum compatibility
- Format preference persisted in localStorage

### Changed
- Default output format changed from Markdown to TOON
- Refactored JavaScript to use structured error data extraction

## [0.1.4] - 2024-12-29

### Added
- Initial release
- "Copy for AI" button on Rails development error pages
- Copies error details as formatted Markdown
- Includes error type, message, source code, stack traces, and request info
- Compatible with Rails 7.0+ and 8.0+
- Styled to match Rails error page aesthetics
- Clipboard API with fallback for older browsers

### Technical Details
- Middleware-based injection (inserted before ActionDispatch::DebugExceptions)
- Automatic detection of Rails debug error pages
- Multiple fallback strategies for button placement
- Development-only activation

