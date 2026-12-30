# frozen_string_literal: true

require "spec_helper"
RSpec.describe Idempo::Store::Redis do
  let(:mock_redis) { double("RedisClient") }
  let(:store) { described_class.new(mock_redis) }

  describe "#set dan #get" do
    it "menyimpan dan membaca data dalam format JSON" do
      payload = { status: 200, headers: { "content-type": "application/json" }, body: ["ok"] }

      expect(mock_redis).to receive(:set).with("idempo:1", JSON.generate(payload), ex: 3600)
      store.set("idempo:1", payload, ttl: 3600)

      allow(mock_redis).to receive(:get).with("idempo:1").and_return(JSON.generate(payload))
      expect(store.get("idempo:1")).to eq(payload)
    end
  end

  describe "#acquire_lock" do
    it "mengembalikan true jika lock berhasil didapatkan" do
      allow(mock_redis).to receive(:set).with("lock:idempo:1", "1", nx: true, ex: 30).and_return(true)
      expect(store.acquire_lock("idempo:1", ttl: 30)).to be true
    end

    it "mengembalikan false jika lock sudah dipegang proses lain" do
      allow(mock_redis).to receive(:set).with("lock:idempo:1", "1", nx: true, ex: 30).and_return(false)
      expect(store.acquire_lock("idempo:1", ttl: 30)).to be false
    end
  end

  describe "#release_lock" do
    it "menghapus lock key dari Redis" do
      expect(mock_redis).to receive(:del).with("lock:idempo:1")
      store.release_lock("idempo:1")
    end
  end
end
