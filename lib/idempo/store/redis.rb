# frozen_string_literal: true

require "json"

module Idempo
  module Store
    class Redis < Base
      # Initialize the Redis store with a Redis client.
      # @param redis_client [Redis] An instance of a Redis client (e.g., from the 'redis' gem).
      def initialize(redis_client)
        # Initialize the Redis store with the provided Redis client.
        @redis = redis_client
      end

      # Get the value associated with the given key from the Redis store.
      # If the key exists, parse the stored JSON value and return it as a Ruby hash.
      # If the key does not exist or if there is a JSON parsing error, return nil.
      # @param key [String] The key to retrieve the value for.
      # @return [Object] The value associated with the key, or nil if the key does not exist or if there is a parsing error.
      def get(key)
        # Retrieve the raw JSON string from Redis for the given key.
        raw = @redis.get(key)
        # If the raw value is nil (key does not exist), return nil.
        return nil unless raw

        # Parse the raw JSON string into a Ruby hash with symbolized keys.
        JSON.parse(raw, symbolize_names: true)
      rescue JSON::ParserError
        # If there is a JSON parsing error, return nil to indicate that the value could not be retrieved.
        nil
      end

      # Set the value for the given key in the Redis store with a specified time-to-live (TTL).
      # This method stores the value as a JSON string in Redis and sets an expiration time based on the provided TTL.
      # @param key [String] The key to set the value for.
      # @param value [Object] The value to store (will be converted to JSON).
      # @param ttl [Integer] The time-to-live (TTL) in seconds for the stored value. After this time, the value will be automatically removed from Redis.
      def set(key, value, ttl:)
        # Convert the value to a JSON string and store it in Redis with the specified TTL.
        @redis.set(key, JSON.generate(value), ex: ttl)
      end

      # Acquire a lock for the given key in the Redis store with a specified time-to-live (TTL).
      # This method is used to prevent concurrent modifications to the same resource.
      # If the lock is already held by another process and has not expired, return false.
      # If the lock is available or has expired, acquire the lock and return true.
      # @param key [String] The key for which to acquire the lock.
      # @param ttl [Integer] The time-to-live (TTL) in seconds for the lock. After this time, the lock will automatically expire.
      # @return [Boolean] Returns true if the lock was successfully acquired, false otherwise.
      def acquire_lock(key, ttl:)
        # Use the Redis SET command with NX (set if not exists) and EX (expiration) options to acquire the lock.
        !!@redis.set("lock:#{key}", "1", nx: true, ex: ttl)
      end

      # Release the lock associated with the given key in the Redis store.
      # This method deletes the lock key from Redis, allowing other processes to acquire the lock.
      # @param key [String] The key for which to release the lock.
      def release_lock(key)
        @redis.del("lock:#{key}")
      end
    end
  end
end
