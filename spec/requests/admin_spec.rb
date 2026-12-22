require "rails_helper"

RSpec.describe "Admin deo", type: :request do
  let(:admin) { create(:user, :admin) }

  # A20 — kapija: samo admin; svaki potez u audit
  it "nije dostupan običnom korisniku ni gostu" do
    get "/admin"
    expect(response).to redirect_to("/login?return_to=%2Fadmin")
    login_as(create(:user))
    get "/admin"
    expect(response).to redirect_to("/")
    get "/admin/sidekiq"
    expect(response).to have_http_status(:not_found)
  end

  it "dashboard, liste i audit se renderuju" do
    login_as(admin)
    create(:character)
    get "/admin"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("model cost today")
    get "/admin/characters"
    expect(response).to have_http_status(:ok)
    get "/admin/users"
    expect(response).to have_http_status(:ok)
    get "/admin/rounds"
    expect(response).to have_http_status(:ok)
    get "/admin/seasons"
    expect(response).to have_http_status(:ok)
    get "/admin/safety_events"
    expect(response).to have_http_status(:ok)
    get "/admin/audit_logs"
    expect(response).to have_http_status(:ok)
  end

  # A21 — lik: nacrt -> odobren (incoming) -> slike odobrene; generisanje u pozadini
  it "odobrava profil i slike, generiše likove u pozadini" do
    login_as(admin)
    character = create(:character, :draft, :with_photo)
    character.photos.update_all(approved_at: nil)
    get "/admin/characters/#{character.id}"
    expect(response.body).to include("to approve")

    # bez odobrene slike profil NE prolazi (lik bez slike ne sme u vilu)
    post "/admin/characters/#{character.id}/approve"
    expect(character.reload).to be_draft
    photo = character.photos.first
    patch "/admin/characters/#{character.id}/photos/#{photo.id}", params: { approve: "1" }
    expect(photo.reload.approved?).to be true
    post "/admin/characters/#{character.id}/approve"
    expect(character.reload).to be_incoming
    expect(character.approved?).to be true
    expect(AuditLog.where(action: %w[character.approve photo.approve]).count).to eq 2

    expect { post "/admin/characters/generate", params: { count: 3 } }.to change { CharacterFactoryJob.jobs.size }.by(1)
    expect(CharacterFactoryJob.jobs.last["args"]).to eq [ 3 ]
  end

  it "pravi i menja lik ručno, interese ograničava na rečnik" do
    login_as(admin)
    post "/admin/characters", params: { character: { name: "Nova", age: 27, city: "Berlin", selectivity: 4, tier: "standard",
                                                    traits: "warm, bubbly", interests: "music, nope, travel", red_flags: "ghosts for a day" } }
    character = Character.find_by!(name: "Nova")
    expect(character).to be_draft
    expect(character.interests).to eq %w[music travel]
    expect(character.red_flags).to eq [ "ghosts for a day" ]
    patch "/admin/characters/#{character.id}", params: { character: { age: 20 } }
    expect(response).to have_http_status(:unprocessable_entity)   # ispod AGE_MIN
    expect(character.reload.age).to eq 27
  end

  it "povlačenje lika zatvara chatove; imunitet se pali i gasi" do
    login_as(admin)
    create(:round, season: create(:season))
    character = create(:character)
    match = create(:match, character: character)
    post "/admin/characters/#{character.id}/immunity"
    expect(character.reload.immune_in?(Round.current)).to be true
    post "/admin/characters/#{character.id}/immunity"
    expect(character.reload.immune_in?(Round.current)).to be false
    post "/admin/characters/#{character.id}/retire"
    expect(character.reload).to be_retired
    expect(match.reload).to be_read_only
  end

  # A22 — plan ručno (beta): Subscription + audit; restrikcija i ban
  it "dodeljuje plan, ograničava i isključuje korisnika" do
    login_as(admin)
    user = create(:user)
    post "/admin/users/#{user.id}/grant_plan", params: { plan_id: Plan.plus.id, days: 30 }
    expect(user.reload.plan).to eq Plan.plus
    expect(user.active_subscription.ends_at).to be_within(1.minute).of(30.days.from_now)
    expect(AuditLog.last.action).to eq "user.grant_plan"

    post "/admin/users/#{user.id}/restrict", params: { reason: "spam" }
    expect(user.reload).to be_restricted
    post "/admin/users/#{user.id}/ban", params: { reason: "abuse" }
    expect(user.reload).to be_banned
    post "/admin/users/#{user.id}/unban"
    expect(user.reload).to be_active
    get "/admin/users?q=#{user.email}"
    expect(response.body).to include(user.email)
  end

  it "runde ručno: otvaranje, bottom 3, eliminacija" do
    login_as(admin)
    post "/admin/rounds/open_now"
    expect(Round.current).to be_nil   # nema aktivne sezone
    season = create(:season)
    create(:character, :incoming)
    post "/admin/rounds/open_now"
    round = Round.current
    expect(round).to be_open
    expect(Character.in_show.count).to eq 1
    post "/admin/rounds/danger_now"
    expect(round.reload).to be_danger
    post "/admin/rounds/eliminate_now"
    expect(round.reload).to be_closed
    expect(AuditLog.where(action: %w[round.open round.danger round.eliminate]).count).to eq 3
    get "/admin/rounds/#{round.id}"
    expect(response).to have_http_status(:ok)
    expect(season.reload).to be_active
  end

  it "sezona: pravljenje i aktiviranje gasi prethodnu" do
    login_as(admin)
    first = create(:season)
    post "/admin/seasons", params: { season: { number: first.number + 1, name: "Season X", language: "en" } }
    second = Season.find_by!(name: "Season X")
    expect(second).to be_draft
    post "/admin/seasons/#{second.id}/activate"
    expect(second.reload).to be_active
    expect(first.reload).to be_finished
  end
end
