# frozen_string_literal: true

require "redis"

# Configure Idempo with Redis store and settings
Idempo.configure do |config|
  # Set the header name for idempotency key to "Idempotency-Key"
  config.header_name  = "Idempotency-Key"
  # Configure the HTTP methods that will be treated as idempotent for the purpose of idempotency handling. In this case, POST, PUT, and PATCH requests will be considered idempotent.
  config.http_methods = %w[POST PATCH].freeze
  # Set the time-to-live (TTL) for cached responses to 12 hours (in seconds), allowing for a longer duration of idempotency handling.
  config.ttl          = Integer(ENV.fetch("IDEMPO_TTL", "86400"))       
  # Sets the time-to-live (in seconds) for a distributed lock while a request with an Idempotency-Key is being processed—the default value in `app.rb` is 15 seconds.
  config.lock_ttl     = Integer(ENV.fetch("IDEMPO_LOCK_TTL", "15"))   
  # The line `config.key_prefix = ENV.fetch("IDEMPO_PREFIX", "idempo:payment")` sets the prefix (namespace) for the key names used by the `idempo` gem when storing response caches or locks in Redis (defaulting to "idempo:payment" if the `IDEMPO_PREFIX` environment variable is not set).
  config.key_prefix   = ENV.fetch("IDEMPO_PREFIX", "idempo:billing")

  if Rails.env.test?
    # Setting an in-memory storage backend (within the Ruby process's RAM) as the storage adapter for the idempo gem.
    config.store = Idempo::Store::Memory.new
  else
    redis_client = Redis.new(
      url: ENV.fetch("REDIS_URL", "redis://localhost:6379/0"),
      reconnect_attempts: 3
    )
    # The storage adapter used by Gem Idempo to store response caches and distributed locks—in this case, utilizing Redis via a previously created `redis_client` instance.
    config.store = Idempo::Store::Redis.new(redis_client)
  end
end