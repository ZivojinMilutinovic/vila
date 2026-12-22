require "rails_helper"

RSpec.describe "Javne strane", type: :request do
  # A33 — početna, kako radi, Plus, AI, pravni tekstovi sa verzijom; bez „dating" u marketingu (pozicioniranje: show/igra)
  it "renderuju se bez naloga i nose AI oznaku i verziju pravnih tekstova" do
    create(:character, :with_photo, name: "Tilda")
    get "/"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Tilda")
    expect(response.body).to include("AI character")

    get "/how-it-works"
    expect(response).to have_http_status(:ok)
    get "/plus"
    expect(response.body).to include(Plan.plus.daily_message_limit.to_s)
    get "/about-ai"
    expect(response).to have_http_status(:ok)
    get "/terms"
    expect(response.body).to include("Version #{Legal::DOCS[:terms][:version]}")
    get "/privacy"
    expect(response.body).to include("Version #{Legal::DOCS[:privacy][:version]}")
    get "/cast"
    expect(response.body).to include("Tilda")
    get "/up"
    expect(response).to have_http_status(:ok)
  end

  it "marketinški tekst ne koristi reč dating (pravila prodavnica i oglašavanja)" do
    %w[/ /how-it-works /plus /about-ai].each do |path|
      get path
      expect(response.body.downcase).not_to include("dating app"), "#{path} pominje dating app"
    end
  end

  it "slika lika se servira kroz ActiveStorage, placeholder bez slike" do
    with_photo = create(:character, :with_photo)
    without = create(:character)
    get "/cast/#{with_photo.id}"
    expect(response.body).to include("/rails/active_storage/representations/")   # PNG kroz varijantu, ne original
    get "/cast/#{without.id}"
    expect(response.body).to include("data:image/svg+xml")
  end
end
