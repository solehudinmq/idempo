# frozen_string_literal: true

module Idempo
  class Configuration
    attr_accessor :header_name, :store, :ttl, :lock_ttl, :http_methods, :key_prefix

    # Initialize the configuration with default values.
    def initialize
      # Set the default header name for the Idempotency-Key.
      @header_name  = "Idempotency-Key"
      # Set the default store to an in-memory store. Users can override this with a different store (e.g., Redis).
      @store        = Store::Memory.new
      # Set the default time-to-live (TTL) for cached responses to 24 hours (in seconds).
      @ttl          = 86_400 # 24 hours
      # Set the default lock time-to-live (TTL) to 30 seconds to prevent deadlocks in case of server crashes or long-running requests.
      @lock_ttl     = 30 # 30 seconds (prevents deadlock if server crashes)
      # Set the default HTTP methods that are considered idempotent for the purpose of idempotency handling. By default, only POST and PATCH requests are treated as idempotent.
      @http_methods = %w[POST PATCH].freeze
      # Set the default key prefix for storing idempotency keys in the store. This helps to avoid key collisions with other data in the store.
      @key_prefix   = "idempo"
    end
  end
end
