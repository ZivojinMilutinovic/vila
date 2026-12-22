require "rails_helper"

RSpec.describe "Onboarding (18+ kapija + vibe kviz)", type: :request do
  let(:answers) { { "friday" => "out", "weekend" => "city", "humor" => "dry", "date" => "concert", "drive" => "people" } }

  # A3 — bez kviza nema igre; kviz računa oznake iz odgovora
  it "neprošao kviz blokira swipe, chat i glasanje; prolazak računa oznake" do
    user = create(:user, :fresh)
    login_as(user)
    get "/swipe"
    expect(response).to redirect_to("/welcome")
    get "/matches"
    expect(response).to redirect_to("/welcome")

    post "/welcome", params: { answers: answers.except("drive") }
    expect(response).to redirect_to("/welcome")
    expect(user.reload.onboarded?).to be false

    post "/welcome", params: { answers: answers, nickname: "Zed" }
    expect(response).to redirect_to("/swipe")
    user.reload
    expect(user.onboarded?).to be true
    expect(user.nickname).to eq "Zed"
    expect(user.vibe_tags).to include("nightlife", "music", "travel", "humor", "romance")
    expect(user.vibe_answers["friday"]).to eq "out"
  end

  it "nadimak je obavezan (modelu ide nadimak, nikad email)" do
    user = create(:user, :fresh, nickname: nil)
    login_as(user)
    post "/welcome", params: { answers: answers }
    expect(response).to redirect_to("/welcome")
    expect(user.reload.onboarded?).to be false
    post "/welcome", params: { answers: answers, nickname: "  Zed  " }
    expect(user.reload.nickname).to eq "Zed"
    expect(user.onboarded?).to be true
  end

  it "Google nalog potvrđuje 18+ na kvizu, ne pre" do
    user = create(:user, :google, password: "password123")
    login_as(user)
    post "/welcome", params: { answers: answers }
    expect(response).to redirect_to("/welcome")
    expect(user.reload.age_confirmed?).to be false

    post "/welcome", params: { answers: answers, adult: "1" }
    expect(response).to redirect_to("/swipe")
    user.reload
    expect(user.age_confirmed?).to be true
    expect(user.terms_version).to eq Legal.terms_version
  end

  it "Vibe.tags_for ignoriše nepoznate odgovore" do
    expect(Vibe.tags_for({ "friday" => "nope", "weekend" => "hike" })).to eq %w[outdoors fitness]
    expect(Vibe.complete?(answers)).to be true
    expect(Vibe.complete?(answers.merge("humor" => "x"))).to be false
  end
end
