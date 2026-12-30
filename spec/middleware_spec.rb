# frozen_string_literal: true

require "spec_helper"
require "json"

RSpec.describe Idempo::Middleware do
  include Rack::Test::Methods

  let(:store) { Idempo::Store::Memory.new }
  let(:call_count) { { count: 0 } }
  let(:mock_status) { 201 }

  let(:downstream_app) do
    lambda do |env|
      call_count[:count] += 1
      body = JSON.generate({ tx_id: "tx_#{call_count[:count]}" })
      [
        mock_status,
        { "content-type" => "application/json" },
        [body]
      ]
    end
  end

  let(:app) do
    Idempo.configure { |c| c.store = store }
    described_class.new(downstream_app)
  end

  context "ketika request tanpa Idempotency-Key" do
    it "tetap mengeksekusi aplikasi setiap kali dipanggil" do
      post "/payments", JSON.generate({ amount: 100 }), "CONTENT_TYPE" => "application/json"
      post "/payments", JSON.generate({ amount: 100 }), "CONTENT_TYPE" => "application/json"

      expect(call_count[:count]).to eq(2)
    end
  end

  context "ketika request dengan Idempotency-Key yang sama" do
    it "mengeksekusi aplikasi sekali dan mengembalikan response dari cache" do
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

  context "ketika Idempotency-Key dipakai ulang dengan payload berbeda" do
    it "mengembalikan 422 Unprocessable Entity" do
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

  context "ketika terjadi concurrent request (race condition)" do
    it "mengembalikan 409 Conflict jika lock sedang dipegang" do
      # Simulasi lock sedang dipegang node lain
      store.acquire_lock("idempo:req-locked", ttl: 30)

      header "Idempotency-Key", "req-locked"
      post "/payments", JSON.generate({ amount: 100 })

      expect(last_response.status).to eq(409)
      expect(call_count[:count]).to eq(0)
    end
  end

  context "ketika aplikasi mengembalikan error 5xx" do
    let(:mock_status) { 500 }

    it "tidak menyimpan response ke cache sehingga client bisa retry" do
      header "Idempotency-Key", "req-error-500"
      post "/payments", JSON.generate({ amount: 100 })
      post "/payments", JSON.generate({ amount: 100 })

      expect(call_count[:count]).to eq(2)
    end
  end
end
