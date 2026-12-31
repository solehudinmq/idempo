# frozen_string_literal: true

require "sinatra/base"
require "json"
require "securerandom"
require "redis"
require "idempo"

class PaymentServiceApp < Sinatra::Base
  configure do
    # Set environment and error handling based on APP_ENV variable (default to production)
    set :environment, ENV.fetch("APP_ENV", "production").to_sym
    set :show_exceptions, false
    set :raise_errors, false

    # Configure Redis client with URL from environment variable or default to localhost
    redis_url = ENV.fetch("REDIS_URL", "redis://localhost:6379/0")
    # Create a Redis client with reconnect attempts
    redis_client = Redis.new(url: redis_url, reconnect_attempts: 3)

    # Configure Idempo with Redis store and settings
    Idempo.configure do |config|
      # Set the header name for idempotency key to "Idempotency-Key"
      config.header_name  = "Idempotency-Key"
      # Configure the HTTP methods that will be treated as idempotent for the purpose of idempotency handling. In this case, POST, PUT, and PATCH requests will be considered idempotent.
      config.http_methods = %w[POST PUT PATCH].freeze
      # Set the time-to-live (TTL) for cached responses to 12 hours (in seconds), allowing for a longer duration of idempotency handling.
      config.ttl          = Integer(ENV.fetch("IDEMPO_TTL", "43200"))
      # Sets the time-to-live (in seconds) for a distributed lock while a request with an Idempotency-Key is being processed—the default value in `app.rb` is 15 seconds.
      config.lock_ttl     = Integer(ENV.fetch("IDEMPO_LOCK_TTL", "15"))
      # The line `config.key_prefix = ENV.fetch("IDEMPO_PREFIX", "idempo:payment")` sets the prefix (namespace) for the key names used by the `idempo` gem when storing response caches or locks in Redis (defaulting to "idempo:payment" if the `IDEMPO_PREFIX` environment variable is not set).
      config.key_prefix   = ENV.fetch("IDEMPO_PREFIX", "idempo:payment")
      # The storage adapter used by Gem Idempo to store response caches and distributed locks—in this case, utilizing Redis via a previously created `redis_client` instance.
      config.store        = Idempo::Store::Redis.new(redis_client)
    end
  end

  # Use Idempo middleware to handle idempotency for specified HTTP methods
  use Idempo::Middleware

  # Define a health check endpoint to verify the service is running
  get "/health" do
    content_type :json
    status 200
    { status: "ok", service: "payment-service" }.to_json
  end

  # Define an endpoint to create a new charge, validating input and returning a simulated response
  post "/v1/charges" do
    content_type :json
    data = parse_json_body!

    amount = data["amount"]
    order_id = data["order_id"]

    if amount.nil? || !amount.is_a?(Numeric) || amount <= 0 || order_id.to_s.strip.empty?
      halt 422, json_error("Validation failed", "amount (> 0) and order_id are required")
    end

    status 201
    {
      charge_id: "ch_#{SecureRandom.uuid}",
      order_id: order_id,
      amount: amount,
      currency: data.fetch("currency", "IDR"),
      status: "authorized"
    }.to_json
  end

  # Define an endpoint to capture a charge by ID, returning a simulated response with the captured status and timestamp
  patch "/v1/charges/:id/capture" do
    content_type :json

    status 200
    {
      charge_id: params[:id],
      status: "captured",
      captured_at: Time.now.utc.iso8601
    }.to_json
  end

  # Define an endpoint to update a charge by ID, returning a simulated response with the updated status and metadata
  put "/v1/charges/:id" do
    content_type :json
    data = parse_json_body!

    status 200
    {
      charge_id: params[:id],
      metadata: data.fetch("metadata", {}),
      status: "updated"
    }.to_json
  end

  # Define error handling for JSON parsing errors, returning a 400 Bad Request response with an error message
  error JSON::ParserError do
    content_type :json
    status 400
    json_error("Bad Request", "Invalid JSON payload")
  end

  # Define error handling for 404 Not Found errors, returning a JSON response with an error message
  not_found do
    content_type :json
    json_error("Not Found", "Endpoint not found")
  end

  private

  # Helper method to parse the JSON body of the request, returning an empty hash for empty bodies and raising an error for invalid JSON
  def parse_json_body!
    request.body.rewind
    raw = request.body.read
    return {} if raw.nil? || raw.strip.empty?

    JSON.parse(raw)
  end

  # Helper method to generate a JSON error response with a given error type and message
  def json_error(error, message)
    JSON.generate({ error: error, message: message })
  end
end
