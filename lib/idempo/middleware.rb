# frozen_string_literal: true

require "digest"
require "json"

module Idempo
  class Middleware
    # Initialize the middleware with the Rack application and configuration.
    #
    # @param app [#call] The Rack application.
    # @param config [Idempo::Configuration] The configuration for the middleware.
    def initialize(app, config = Idempo.configuration)
      @app    = app
      @config = config
    end

    # Call method for the Rack middleware.
    #
    # @param env [Hash] The Rack environment.
    # @return [Array] The Rack response as an array of [status, headers, body].
    def call(env)
      # Only process requests with idempotent HTTP methods (e.g., POST, PUT).
      return @app.call(env) unless idempotent_method?(env["REQUEST_METHOD"])

      # Extract the Idempotency-Key from the request headers.
      idempotency_key = extract_header(env)
      # If the Idempotency-Key is missing or empty, proceed with the request without idempotency handling.
      return @app.call(env) if idempotency_key.nil? || idempotency_key.strip.empty?

      # Compute a fingerprint for the request based on its method, path, and body content.
      fingerprint = compute_fingerprint(env)
      # Construct a unique storage key for caching the response based on the Idempotency-Key and a configured prefix.
      storage_key = "#{@config.key_prefix}:#{idempotency_key}"

      # 1. Check if a cached response exists for the given Idempotency-Key.
      cached = @config.store.get(storage_key)
      return validate_or_replay(cached, fingerprint) if cached

      # 2. Acquire a lock to prevent concurrent processing of the same Idempotency-Key.
      unless @config.store.acquire_lock(storage_key, ttl: @config.lock_ttl)
        return conflict_response("Request with this Idempotency-Key is currently being processed.")
      end

      begin
        # Re-check if a cached response exists after acquiring the lock.
        cached = @config.store.get(storage_key)
        return validate_or_replay(cached, fingerprint) if cached

        # Call the downstream application and capture the response.
        status, headers, body = @app.call(env)
        # Convert the response body to an array of chunks for caching.
        body_chunks = []
        # Read the response body and store it in an array to ensure it can be cached and replayed later.
        body.each { |chunk| body_chunks << chunk }
        # Close the response body if it responds to the `close` method to free up resources.
        body.close if body.respond_to?(:close)

        # Store the response in the cache only if the status code is less than 500 (indicating a successful or client error response).
        if status < 500
          # Transform the headers to ensure they are serializable (convert keys to strings).
          serializable_headers = headers.transform_keys(&:to_s)
          # Store the response details in the configured store with a time-to-live (TTL) for expiration.
          @config.store.set(
            storage_key,
            {
              fingerprint: fingerprint,
              status: status,
              headers: serializable_headers,
              body: body_chunks
            },
            ttl: @config.ttl
          )
        end

        # Return the response to the client.
        [status, headers, body_chunks]
      ensure
        # Release the lock to allow other requests with the same Idempotency-Key to be processed.
        @config.store.release_lock(storage_key)
      end
    end

    private

    # Check if the HTTP method is considered idempotent based on the configured methods.
    #
    # @param method [String] The HTTP method to check.
    # @return [Boolean] True if the method is idempotent, false otherwise.
    def idempotent_method?(method)
      # Check if the method is included in the list of idempotent HTTP methods.
      @config.http_methods.include?(method.to_s.upcase)
    end

    # Extract the Idempotency-Key from the Rack environment headers.
    #
    # @param env [Hash] The Rack environment.
    # @return [String, nil] The extracted Idempotency-Key or nil if not present.
    def extract_header(env)
      # Construct the Rack header key based on the configured header name (e.g., "HTTP_IDEMPOTENCY_KEY").
      rack_key = "HTTP_#{@config.header_name.upcase.tr("-", "_")}"
      # Return the value of the Idempotency-Key from the Rack environment.
      env[rack_key]
    end

    # Compute a fingerprint for the request based on its method, path, and body content.
    #
    # @param env [Hash] The Rack environment.
    # @return [String] The computed fingerprint as a SHA256 hex digest.
    def compute_fingerprint(env)
      # Read the request body from the Rack input stream and compute a SHA256 hash based on the request method, path, and body content.
      input = env["rack.input"]
      # Read the entire body content from the input stream, or use an empty string if the input is nil.
      body_content = input ? input.read : ""
      # Rewind the input stream to allow downstream applications to read the body again.
      input&.rewind

      # Compute and return the SHA256 hex digest of the concatenated request method, path, and body content.
      Digest::SHA256.hexdigest("#{env["REQUEST_METHOD"]}:#{env["PATH_INFO"]}:#{body_content}")
    end

    # Validate the cached response against the current request fingerprint or replay the cached response if valid.
    #
    # @param cached [Hash] The cached response data.
    # @param current_fingerprint [String] The fingerprint of the current request.
    # @return [Array] The Rack response as an array of [status, headers, body] or an error response if the fingerprints do not match.
    def validate_or_replay(cached, current_fingerprint)
      # If the cached fingerprint does not match the current request fingerprint, return an error response indicating that the Idempotency-Key was reused with a different request payload.
      if cached[:fingerprint] != current_fingerprint
        return unprocessable_response("Idempotency-Key reused with a different request payload.")
      end

      # If the fingerprints match, replay the cached response by returning the cached status, headers, and body.
      headers = (cached[:headers] || {}).dup
      # Add a custom header to indicate that the response is being replayed due to idempotency.
      headers["X-Idempotent-Replayed"] = "true"
      # Return the cached response as an array of [status, headers, body].
      [cached[:status], headers, cached[:body]]
    end

    # Generate a conflict response with a 409 status code and a JSON payload.
    #
    # @param message [String] The error message to include in the response.
    # @return [Array] The Rack response as an array of [status, headers, body].
    def conflict_response(message)
      json_response(409, { error: "Conflict", message: message })
    end

    # Generate an unprocessable entity response with a 422 status code and a JSON payload.
    #
    # @param message [String] The error message to include in the response.
    # @return [Array] The Rack response as an array of [status, headers, body].
    def unprocessable_response(message)
      json_response(422, { error: "Unprocessable Entity", message: message })
    end

    # Generate a JSON response with the specified status code and payload.
    #
    # @param status [Integer] The HTTP status code for the response.
    # @param payload [Hash] The JSON payload to include in the response body.
    # @return [Array] The Rack response as an array of [status, headers, body].
    def json_response(status, payload)
      body = JSON.generate(payload)
      [
        status,
        { "content-type" => "application/json", "content-length" => body.bytesize.to_s },
        [body]
      ]
    end
  end
end
