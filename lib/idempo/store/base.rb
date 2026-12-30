# frozen_string_literal: true

module Idempo
  module Store
    class Base
      # Get the value associated with the given key from the store.
      # @param key [String] The key to retrieve the value for.
      # @return [Object] The value associated with the key, or nil if the key does not exist.
      def get(key)
        raise NotImplementedError
      end

      # Set the value for the given key in the store with a specified time-to-live (TTL).
      # @param key [String] The key to set the value for.
      # @param value [Object] The value to store.
      # @param ttl [Integer] The time-to-live (TTL) in seconds for the stored value.
      def set(key, value, ttl:)
        raise NotImplementedError
      end

      # Acquire a lock for the given key in the store with a specified time-to-live (TTL).
      # This method is used to prevent concurrent modifications to the same resource.
      # @param key [String] The key for which to acquire the lock.
      # @param ttl [Integer] The time-to-live (TTL) in seconds for the lock. After this time, the lock will automatically expire.
      # @return [Boolean] Returns true if the lock was successfully acquired, false otherwise.
      def acquire_lock(key, ttl:)
        raise NotImplementedError
      end

      # Release the lock associated with the given key in the store.
      # @param key [String] The key for which to release the lock.
      def release_lock(key)
        raise NotImplementedError
      end
    end
  end
end
