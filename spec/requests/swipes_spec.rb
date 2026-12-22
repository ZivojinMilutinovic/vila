require "rails_helper"

RSpec.describe "Swipe i match", type: :request do
  let(:user) { create(:user) }

  # Determinističan „kockica": rand vraća zadatu vrednost (0.0 = uvek match, 0.99 = nikad)
  def rng(value)
    double("rng", rand: value)
  end

  # A4 — deck prikazuje samo odobrene likove u showu; nacrt i eliminisana ne
  it "deck pokazuje samo odobrene likove u vili" do
    create(:character, :draft, name: "Draftina")
    create(:character, :eliminated, name: "Gonea")
    live = create(:character, name: "Livia")
    login_as(user)
    get "/swipe"
    expect(response.body).to include("Livia")
    expect(response.body).not_to include("Draftina")
    expect(response.body).not_to include("Gonea")
    expect(response.body).to include("AI")   # bedž na kartici

    post "/swipes", params: { character_id: live.id, direction: "pass" }
    follow_redirect!
    expect(response.body).to include("met everyone")
  end

  # A5 — like + match: Match, Conversation sa tokenom, prva poruka lika u redu
  it "like koji uzvrati pravi match, chat i naručuje prvu poruku lika" do
    character = create(:character)
    result = Swipes::Record.call(user: user, character: character, direction: "like", rng: rng(0.0))
    expect(result.matched?).to be true
    expect(result.match).to be_active
    expect(result.conversation.token.length).to eq 24
    expect(CharacterOpenerJob.jobs.size).to eq 1
    expect(character.reload.matches_count).to eq 1
    expect(MetricEvent.find_by(kind: "match")&.count).to eq 1

    CharacterOpenerJob.drain
    opener = result.conversation.messages.last
    expect(opener).to be_character
    expect(opener).to be_opener
    expect(opener.prompt_tokens).to be > 0
  end

  it "like koji ne uzvrati ostavlja samo swipe" do
    character = create(:character, selectivity: 5)
    result = Swipes::Record.call(user: user, character: character, direction: "like", rng: rng(0.99))
    expect(result.matched?).to be false
    expect(Match.count).to eq 0
    expect(user.swipes.like.count).to eq 1
    # isti lik dvaput = nema greške, vraća postojeći swipe
    again = Swipes::Record.call(user: user, character: character, direction: "like", rng: rng(0.0))
    expect(again.matched?).to be false
    expect(user.swipes.count).to eq 1
  end

  # A6 — garancija: posle 3 like-a bez match-a sledeći like sigurno prolazi
  it "novom korisniku garantuje match posle tri odbijanja" do
    3.times { Swipes::Record.call(user: user, character: create(:character, selectivity: 5), direction: "like", rng: rng(0.99)) }
    expect(Match.count).to eq 0
    result = Swipes::Record.call(user: user, character: create(:character, selectivity: 5), direction: "like", rng: rng(0.99))
    expect(result.matched?).to be true
  end

  # A7 — limit aktivnih chatova (free: 3): četvrti match čeka (waiting), bez prve poruke
  it "match preko limita chatova čeka na Plus ili zatvaranje chata" do
    3.times { Swipes::Record.call(user: user, character: create(:character), direction: "like", rng: rng(0.0)) }
    result = Swipes::Record.call(user: user, character: create(:character, name: "Fourth"), direction: "like", rng: rng(0.0))
    expect(result.match).to be_waiting
    expect(CharacterOpenerJob.jobs.size).to eq 3

    login_as(user)
    get "/matches"
    expect(response.body).to include("Fourth")
    expect(response.body).to include("Waiting")
  end

  it "kroz kontroler: rezultat se vidi na sledećem ekranu, tuđ/nepostojeći lik ne puca" do
    character = create(:character, name: "Mira")
    login_as(user)
    allow(Matching::Decide).to receive(:new).and_wrap_original { |m, *args, **kw| m.call(*args, **kw.merge(rng: rng(0.0))) }
    post "/swipes", params: { character_id: character.id, direction: "like" }
    expect(response).to redirect_to("/swipe")
    follow_redirect!
    expect(response.body).to include("a match")
    expect(response.body).to include("/chat/#{Conversation.last.token}")

    post "/swipes", params: { character_id: 999_999, direction: "like" }
    expect(response).to redirect_to("/swipe")
    post "/swipes", params: { character_id: create(:character).id, direction: "sideways" }
    expect(response).to redirect_to("/swipe")
  end

  it "Matching::Decide: preklapanje, granice verovatnoće, izbirljivost" do
    character = create(:character, persona: { "interests" => %w[music nightlife humor] })
    decide = Matching::Decide.new(user, character)
    expect(decide.overlap).to eq 1.0
    expect(decide.probability).to be_within(0.001).of(0.8)
    picky = Matching::Decide.new(user, create(:character, selectivity: 5, persona: { "interests" => %w[books] }))
    expect(picky.overlap).to eq 0.0
    expect(picky.probability).to be_within(0.001).of(0.19)
    expect(decide.initial_affinity).to eq 50
  end
end
