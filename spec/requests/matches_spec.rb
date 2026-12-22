require "rails_helper"

RSpec.describe "Chatovi: limit, čekanje, zatvaranje, druga šansa", type: :request do
  let(:user) { create(:user) }

  def rng(value)
    double("rng", rand: value)
  end

  # A40 — waiting match postaje aktivan kad se oslobodi mesto (zatvaranje chata) ili kad stigne Plus; prva poruka ide tada
  it "zatvaranje chata pušta match koji je čekao i naručuje njegovu prvu poruku" do
    %w[Alpha Beta Gamma].each { |n| Swipes::Record.call(user: user, character: create(:character, name: n), direction: "like", rng: rng(0.0)) }
    waiting = Swipes::Record.call(user: user, character: create(:character, name: "Waiting"), direction: "like", rng: rng(0.0)).match
    expect(waiting).to be_waiting
    CharacterOpenerJob.jobs.clear

    first = user.matches.active.order(:id).first
    login_as(user)
    delete "/chat/#{first.conversation.token}"
    expect(response).to redirect_to("/matches")
    expect(first.reload).to be_ended
    expect(waiting.reload).to be_active
    expect(CharacterOpenerJob.jobs.size).to eq 1
    expect(CharacterOpenerJob.jobs.first["args"]).to eq [ waiting.conversation.id ]

    get "/matches"
    # Potvrda (flash „Chat with Alpha closed.") s pravom pominje ime — zato se proverava da nema REDA zatvorenog chata
    # (njegovog tokena), a ne imena (prvi rspec prolaz, 07.10.2026)
    expect(response.body).to include("Chat with #{first.character.name} closed.")
    expect(response.body).not_to include(first.conversation.token)
    expect(response.body).to include("Waiting")
  end

  it "Plus odmah pušta sve koji su čekali; lik koja je u međuvremenu ispala ide u read_only" do
    3.times { Swipes::Record.call(user: user, character: create(:character), direction: "like", rng: rng(0.0)) }
    gone = create(:character, name: "Gone")
    w1 = Swipes::Record.call(user: user, character: gone, direction: "like", rng: rng(0.0)).match
    w2 = Swipes::Record.call(user: user, character: create(:character, name: "Stays"), direction: "like", rng: rng(0.0)).match
    gone.update!(status: :eliminated)
    Subscription.grant!(user: user, plan: Plan.plus, days: 30)
    expect(w1.reload).to be_read_only
    expect(w2.reload).to be_active
  end

  # A41 — top lik (fan favourite) daje match samo sa Plus-om; posle Plus-a vraća se u deck (druga šansa odmah)
  it "fan favourite je zaključana bez Plus-a i vraća se u deck posle Plus-a" do
    top = create(:character, :top, name: "Star")
    result = Swipes::Record.call(user: user, character: top, direction: "like", rng: rng(0.0))
    expect(result.locked?).to be true
    expect(result.matched?).to be false
    expect(Character.deck_for(user)).not_to include(top)

    login_as(user)
    allow(Matching::Decide).to receive(:new).and_wrap_original { |m, *args, **kw| m.call(*args, **kw.merge(rng: rng(0.0))) }
    post "/swipes", params: { character_id: create(:character, :top).id, direction: "like" }
    follow_redirect!
    expect(response.body).to include("fan favourite")

    Subscription.grant!(user: user, plan: Plan.plus, days: 30)
    expect(Character.deck_for(user)).to include(top)
    again = Swipes::Record.call(user: user, character: top, direction: "like", rng: rng(0.0))
    expect(again.matched?).to be true
    expect(again.locked?).to be false
    expect(user.swipes.where(character: top).count).to eq 1
  end

  it "druga šansa: Plus posle 24 h ponovo vidi lik koja nije uzvratila; free ne" do
    passed = create(:character, name: "Passed", selectivity: 5)
    Swipes::Record.call(user: user, character: passed, direction: "like", rng: rng(0.99))
    expect(Character.deck_for(user)).not_to include(passed)
    Subscription.grant!(user: user, plan: Plan.plus, days: 30)
    expect(Character.deck_for(user)).not_to include(passed)   # još nije prošlo 24 h
    travel_to 25.hours.from_now do
      expect(Character.deck_for(user)).to include(passed)
      result = Swipes::Record.call(user: user, character: passed, direction: "like", rng: rng(0.0))
      expect(result.matched?).to be true
    end
    free = create(:user)
    Swipes::Record.call(user: free, character: passed, direction: "like", rng: rng(0.99))
    travel_to 25.hours.from_now do
      expect(Character.deck_for(free)).not_to include(passed)
    end
  end

  # A42 — dupli like (dupli tap, Back pa klik) vraća isti rezultat, bez 500
  it "dupli like ne puca i vraća postojeći chat" do
    character = create(:character, name: "Dup")
    login_as(user)
    allow(Matching::Decide).to receive(:new).and_wrap_original { |m, *args, **kw| m.call(*args, **kw.merge(rng: rng(0.0))) }
    post "/swipes", params: { character_id: character.id, direction: "like" }
    post "/swipes", params: { character_id: character.id, direction: "like" }
    expect(response).to redirect_to("/swipe")
    follow_redirect!
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("/chat/#{Conversation.last.token}")
    expect(user.swipes.count).to eq 1
    expect(Match.count).to eq 1
  end
end
