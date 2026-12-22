require "rails_helper"

# A30 — Rack::Attack: prijava 10/10 min po IP, registracija 5/h po IP
RSpec.describe "Rate limiting", type: :request do
  around do |example|
    store = Rack::Attack.cache.store
    Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new
    example.run
  ensure
    Rack::Attack.cache.store = store
  end

  it "prijava posle 10 pokušaja dobija 429 sa Retry-After" do
    10.times { post "/login", params: { email: "x@example.com", password: "wrong" } }
    post "/login", params: { email: "x@example.com", password: "wrong" }
    expect(response).to have_http_status(:too_many_requests)
    expect(response.headers["Retry-After"]).to be_present
    expect(response.body).to include("Too many requests")
  end

  it "registracija je ograničena na 5 na sat po IP" do
    5.times { |i| post "/signup", params: { email: "u#{i}@example.com", password: "password123", adult: "1" } }
    post "/signup", params: { email: "u9@example.com", password: "password123", adult: "1" }
    expect(response).to have_http_status(:too_many_requests)
    expect(User.where(email: "u9@example.com")).not_to exist
  end
end
