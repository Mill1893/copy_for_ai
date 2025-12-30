# Copy for AI

A Rails gem that adds a **"Copy for AI"** button to development error pages, allowing you to copy error details as formatted Markdown optimized for AI agent consumption.

## Features

- Adds a styled button to Rails development error pages
- Extracts comprehensive error information:
  - Error type and message
  - Source code with file and line number
  - Application stack trace
  - Full stack trace
  - Request details and parameters
- Formats output as clean Markdown for easy LLM parsing
- Zero configuration required
- Only active in development environment

## Installation

Add this line to your application's Gemfile:

```ruby
group :development do
  gem 'copy_for_ai'
end
```

And then execute:

```bash
bundle install
```

That's it! The gem automatically hooks into Rails and adds the button to error pages.

## Usage

1. When your Rails app encounters an error in development, you'll see the standard Rails error page
2. Look for the **"Copy for AI"** button in the header area (near the trace toggle buttons)
3. Click the button to copy all error details to your clipboard
4. Paste the Markdown into your AI assistant of choice

### Example Output

When you click "Copy for AI", you'll get formatted Markdown like this:

```markdown
# Rails Error: NoMethodError

## Error Message

undefined method `foo' for nil:NilClass

## Source Code

**File:** `app/controllers/users_controller.rb`
**Line:** 15

​```ruby
  def show
    @user = User.find(params[:id])
    @user.foo  # Error occurs here
  end
​```

## Application Trace

​```
app/controllers/users_controller.rb:15:in `show'
​```

## Full Trace

​```
app/controllers/users_controller.rb:15:in `show'
actionpack (7.0.0) lib/action_controller/metal/basic_implicit_render.rb:6:in `send_action'
...
​```

## Request Details

- **URL:** /users/1
- **Method:** GET
- **Parameters:**
​```
{"id"=>"1"}
​```
```

## Configuration

Currently, the gem works out of the box with no configuration needed. It automatically:

- Detects Rails development environment
- Identifies Rails error pages
- Injects the copy button with appropriate styling

## Requirements

- Ruby >= 2.7.0
- Rails 7.0+ or Rails 8.0+

**Tested with:**
- Rails 7.0, 7.1, 7.2
- Rails 8.0

## Development

After checking out the repo, run `bundle install` to install dependencies.

To install this gem onto your local machine, run:

```bash
bundle exec rake install
```

## Contributing

Bug reports and pull requests are welcome on GitHub.

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

