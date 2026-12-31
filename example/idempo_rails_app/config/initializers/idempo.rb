# frozen_string_literal: true

require "redis"

# 
Idempo.configure do |config|
  config.header_name  = "Idempotency-Key"
  config.http_methods = %w[POST PATCH].freeze
  config.ttl          = Integer(ENV.fetch("IDEMPO_TTL", "86400"))       # 24 hours
  config.lock_ttl     = Integer(ENV.fetch("IDEMPO_LOCK_TTL", "15"))    # 15 seconds
  config.key_prefix   = ENV.fetch("IDEMPO_PREFIX", "idempo:billing")

  if Rails.env.test?
    config.store = Idempo::Store::Memory.new
  else
    redis_client = Redis.new(
      url: ENV.fetch("REDIS_URL", "redis://localhost:6379/0"),
      reconnect_attempts: 3
    )
    config.store = Idempo::Store::Redis.new(redis_client)
  end
end