# frozen_string_literal: true

require "spec_helper"
require "json"

RSpec.describe Idempo::Middleware do
  # Rack::Test::Methods provides a simple way to test Rack applications.
  include Rack::Test::Methods

  # Define a simple Rack application that simulates a downstream service.
  let(:store) { Idempo::Store::Memory.new }
  # A hash to keep track of how many times the downstream application has been called.
  let(:call_count) { { count: 0 } }
  # The mock_status variable allows us to simulate different HTTP response statuses from the downstream application.
  let(:mock_status) { 201 }

  # Define a downstream application that increments the call count and returns a JSON response with a transaction ID.
  let(:downstream_app) do
    # A simple Rack application that simulates a downstream service.
    lambda do |env|
      # Increment the call count each time the downstream application is called.
      call_count[:count] += 1
      # Generate a JSON response body that includes a transaction ID based on the current call count.
      body = JSON.generate({ tx_id: "tx_#{call_count[:count]}" })
      # Return a Rack-compatible response array consisting of the status, headers, and body.
      [
        mock_status,
        { "content-type" => "application/json" },
        [body]
      ]
    end
  end

  # Define the Rack application under test, which is the Idempo middleware wrapping the downstream application.
  let(:app) do
    Idempo.configure { |c| c.store = store }
    described_class.new(downstream_app)
  end

  context "when a request is made without an Idempotency-Key" do
    it "continue to execute the application each time it is called" do
      post "/payments", JSON.generate({ amount: 100 }), "CONTENT_TYPE" => "application/json"
      post "/payments", JSON.generate({ amount: 100 }), "CONTENT_TYPE" => "application/json"

      expect(call_count[:count]).to eq(2)
    end
  end

  context "when making a request with the same Idempotency-Key" do
    it "execute the application once and return the response from the cache" do
      header "Idempotency-Key", "req-abc-123"
      header "Content-Type", "application/json"

      post "/payments", JSON.generate({ amount: 500 })
      first_response = JSON.parse(last_response.body)
      expect(last_response.status).to eq(201)
      expect(last_response.headers["X-Idempotent-Replayed"]).to be_nil

      post "/payments", JSON.generate({ amount: 500 })
      second_response = JSON.parse(last_response.body)
      expect(last_response.status).to eq(201)
      expect(last_response.headers["X-Idempotent-Replayed"]).to eq("true")
      expect(second_response).to eq(first_response)
      expect(call_count[:count]).to eq(1)
    end
  end

  context "when an Idempotency-Key is reused with a different payload" do
    it "returns 422 Unprocessable Entity" do
      header "Idempotency-Key", "req-mismatch-1"
      header "Content-Type", "application/json"

      post "/payments", JSON.generate({ amount: 100 })
      expect(last_response.status).to eq(201)

      post "/payments", JSON.generate({ amount: 999 })
      expect(last_response.status).to eq(422)
      expect(JSON.parse(last_response.body)["error"]).to eq("Unprocessable Entity")
      expect(call_count[:count]).to eq(1)
    end
  end

  context "when a concurrent request occurs (race condition)" do
    it "returns 409 Conflict if the lock is currently held" do
      # Simulate acquiring a lock for the key "idempo:req-locked" with a TTL of 30 seconds.
      store.acquire_lock("idempo:req-locked", ttl: 30)

      header "Idempotency-Key", "req-locked"
      post "/payments", JSON.generate({ amount: 100 })

      expect(last_response.status).to eq(409)
      expect(call_count[:count]).to eq(0)
    end
  end

  context "when the application returns a 5xx error" do
    let(:mock_status) { 500 }

    it "does not store the response in the cache, allowing the client to retry" do
      header "Idempotency-Key", "req-error-500"
      post "/payments", JSON.generate({ amount: 100 })
      post "/payments", JSON.generate({ amount: 100 })

      expect(call_count[:count]).to eq(2)
    end
  end
end
