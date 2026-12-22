require "rails_helper"

RSpec.describe "Tabla showa i glasanje", type: :request do
  let(:user) { create(:user) }
  let!(:season) { create(:season) }
  let!(:round) { create(:round, season: season) }

  # A15 — jedan besplatan glas dnevno; drugi istog dana odbijen; sutra ponovo
  it "glasanje: jedan glas dnevno po korisniku, nikad plaćen" do
    a = create(:character, name: "Ana")
    b = create(:character, name: "Bea")
    login_as(user)
    post "/votes", params: { character_id: a.id }
    expect(response).to redirect_to("/show")
    expect(round.votes_for(a)).to eq 1
    expect(MetricEvent.find_by(kind: "vote")&.count).to eq 1

    post "/votes", params: { character_id: b.id }
    expect(round.votes_for(b)).to eq 0
    follow_redirect!
    expect(response.body).to include("already voted")

    travel_to Time.current + 1.day do
      post "/votes", params: { character_id: b.id }
      expect(round.votes_for(b)).to eq 1
    end
  end

  it "tabla pokazuje rang po glasovima, bedž opasnosti i odbrojavanje" do
    a = create(:character, name: "Ana")
    b = create(:character, name: "Bea", status: :danger)
    create(:vote, user: create(:user), character: a, round: round)
    get "/show"
    expect(response).to have_http_status(:ok)
    expect(response.body.index("Ana")).to be < response.body.index("Bea")
    expect(response.body).to include("in danger")
    expect(response.body).to include("data-countdown-to-value=\"#{round.elimination_at.iso8601}\"")
    expect(response.body).to include("/login?return_to=%2Fshow")   # gost vidi tablu, glasa posle prijave
  end

  it "bez žive runde glasanje ne prolazi" do
    round.update!(status: :closed)
    login_as(user)
    post "/votes", params: { character_id: create(:character).id }
    expect(Vote.count).to eq 0
    get "/show"
    expect(response.body).to include("Between rounds")
  end

  it "glasanje traži prošao kviz; eliminisana ne može da dobije glas" do
    fresh = create(:user, :fresh)
    login_as(fresh)
    post "/votes", params: { character_id: create(:character).id }
    expect(response).to redirect_to("/welcome")

    login_as(user)
    post "/votes", params: { character_id: create(:character, :eliminated).id }
    expect(Vote.count).to eq 0
  end
end
