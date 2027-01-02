# Idempo

Idempo is a Ruby library for implementing idempotency in our backend systems. This means our systems now have the ability to produce an effect only once, even if the same operation is performed multiple times. This makes our systems more secure during retries and avoids the risk of duplicate data.

## High Flow

The following is a high-level implementation of idempotency using the Idempo library :

![Logo Ruby](./high_flow/idempo.jpeg)

## Requirement

The minimum version of Ruby that must be installed is 3.0.

Requires dependencies to the following gems :

- rack

- redis (optional and recommended)

## Installation

Add this line to your application's Gemfile :

```ruby
# Gemfile
gem 'idempo', git: 'git@github.com:solehudinmq/idempo.git', branch: 'main'
```

Open terminal, and run this :

```bash
open terminal
cd your_ruby_application
bundle install
```

## Usage

To use this library, add this to your code :

```ruby
require "idempo"
```

Do this to perform the configuration setup :

```ruby
Idempo.configure do |config|
	# the name of the HTTP header that the middleware reads to retrieve the idempotency key. example : 'X-Idempotency-Key'
	config.header_name  = <your-value>
	# list of HTTP methods protected by idempotency (requests outside of this list are passed through). example : %w[POST PATCH].freeze
	config.http_methods = <your-value>
	# cache duration for responses (in seconds) for statuses < 500. example : '86_400'
	config.ttl          = <your-value>
	# the duration (in seconds) for which a distributed lock is held while a request is being processed, to prevent deadlocks. example : '15'
	config.lock_ttl     = <your-value>
	# a key prefix/namespace in the storage backend used to separate services or environments. example : 'idempo:billing'
	config.key_prefix   = <your-value>
	# cache and lock storage backend (subclass of Idempo::Store::Base). example : 
	# - Internal Memory
	#		Idempo::Store::Memory.new
	# - Redis
	#		redis_url = ENV.fetch("REDIS_URL", "redis://localhost:6379/0")
	# 	redis_client = Redis.new(url: redis_url, reconnect_attempts: 3)
	#		Idempo::Store::Redis.new(redis_client)
	config.store        = <your-value>
end
```

Add this to make this library work in your Sinatra application :

```ruby
use Idempo::Middleware
```

Do this if you want to reset the configuration :

```ruby
Idempo.reset_configuration!
```

## Example Implementation in Your Application

For examples of applications that use this gem, you can see them here : [example](./example)

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/solehudinmq/idempo. This project is intended to be a safe, welcoming space for collaboration, and contributors are expected to adhere to the [code of conduct](https://github.com/solehudinmq/idempo/blob/main/CODE_OF_CONDUCT.md).

## Code of Conduct

Everyone interacting in the Idempo project's codebases, issue trackers, chat rooms and mailing lists is expected to follow the [code of conduct](https://github.com/solehudinmq/idempo/blob/main/CODE_OF_CONDUCT.md).
