# frozen_string_literal: true

module Idempo
  module Store
    class Memory < Base
      # Initialize a new in-memory store for idempotency keys and their associated data.
      # This store uses a hash to keep track of stored values and their expiration times, as well as locks for concurrency control.
      def initialize
        # Initialize the in-memory store with empty hashes for data and locks.
        @data  = {}
        # Initialize a hash to keep track of locks for concurrency control. Each lock will have an expiration time to prevent deadlocks.
        @locks = {}
        # Initialize a mutex for thread-safe access to the in-memory store.
        @mutex = Mutex.new
      end

      # Get the value associated with the given key from the store.
      # If the key exists and has not expired, return the stored value.
      # If the key does not exist or has expired, return nil.
      # @param key [String] The key to retrieve the value for.
      # @return [Object] The value associated with the key, or nil if the key does not exist or has expired.
      def get(key)
        # Use a mutex to ensure thread-safe access to the in-memory store.
        @mutex.synchronize do
          # Retrieve the entry for the given key from the in-memory store.
          entry = @data[key]
          # If the entry does not exist, return nil.
          return nil unless entry

          # If the entry has expired, delete it from the store and return nil.
          if Time.now.to_f > entry[:expires_at]
            # Delete the expired entry from the in-memory store.
            @data.delete(key)
            # Return nil to indicate that the key has expired and no value is available.
            return nil
          end

          # If the entry exists and has not expired, return the stored value.
          entry[:value]
        end
      end

      # Set the value for the given key in the store with a specified time-to-live (TTL).
      # This method stores the value along with its expiration time, calculated based on the current time and the provided TTL.
      # @param key [String] The key to set the value for.
      # @param value [Object] The value to store.
      # @param ttl [Integer] The time-to-live (TTL) in seconds for the stored value. After this time, the value will be considered expired and will be removed from the store
      def set(key, value, ttl:)
        # Use a mutex to ensure thread-safe access to the in-memory store.
        @mutex.synchronize do
          # Store the value along with its expiration time in the in-memory store.
          @data[key] = { value: value, expires_at: Time.now.to_f + ttl }
        end
      end

      # Acquire a lock for the given key in the store with a specified time-to-live (TTL).
      # This method is used to prevent concurrent modifications to the same resource.
      # If the lock is already held by another process and has not expired, return false.
      # If the lock is available or has expired, acquire the lock and return true.
      # @param key [String] The key for which to acquire the lock.
      # @param ttl [Integer] The time-to-live (TTL) in seconds for the lock. After this time, the lock will automatically expire.
      # @return [Boolean] Returns true if the lock was successfully acquired, false otherwise.
      def acquire_lock(key, ttl:)
        # Use a mutex to ensure thread-safe access to the in-memory store.
        @mutex.synchronize do
          # Check if the lock for the given key exists and has not expired.
          expires_at = @locks[key]
          # If the lock exists and has not expired, return false to indicate that the lock cannot be acquired.
          return false if expires_at && Time.now.to_f < expires_at

          # If the lock does not exist or has expired, acquire the lock by setting its expiration time.
          @locks[key] = Time.now.to_f + ttl

          # Return true to indicate that the lock was successfully acquired.
          true
        end
      end

      # Release the lock associated with the given key in the store.
      # This method removes the lock for the specified key, allowing other processes to acquire the lock.
      # @param key [String] The key for which to release the lock.
      def release_lock(key)
        # Use a mutex to ensure thread-safe access to the in-memory store.
        @mutex.synchronize do
          # Remove the lock for the given key from the in-memory store.
          @locks.delete(key)
        end
      end
    end
  end
end
