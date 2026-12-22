require "rails_helper"

RSpec.describe "Chat sa likom", type: :request do
  let(:user) { create(:user) }
  let(:match) { create(:match, user: user) }
  let(:conversation) { match.conversation }
  let(:turbo) { { "Accept" => "text/vnd.turbo-stream.html" } }

  # A8 — poruka: upis, job sa kašnjenjem, odgovor lika sa tokenima i cenom, dnevni zbir
  it "poruka se upisuje, lik odgovara iz pozadine, trošak se beleži" do
    login_as(user)
    post "/chat/#{conversation.token}/messages", params: { body: "hey, how's the villa?" }, headers: turbo
    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq "text/vnd.turbo-stream.html"
    expect(response.body).to include("is typing")

    expect(conversation.messages.from_user.count).to eq 1
    expect(CharacterReplyJob.jobs.size).to eq 1
    expect(CharacterReplyJob.jobs.first["at"]).to be > Time.current.to_f + 1   # „kuca" 2–7 s
    expect(UsageDay.for(user).messages_count).to eq 1

    CharacterReplyJob.drain
    reply = conversation.messages.from_character.last
    expect(reply).to be_present
    expect(reply.provider).to eq "fake"
    expect(reply.model).to eq Ai::Models.standard
    expect(reply.prompt_tokens).to be > 0
    expect(reply.cost_cents).to be > 0
    usage = UsageDay.for(user)
    expect(usage.prompt_tokens).to eq reply.prompt_tokens
    expect(usage.cost_cents).to eq reply.cost_cents
    expect(match.reload.messages_count).to eq 2
    expect(match.affinity).to eq 13
  end

  it "odgovor lika se može zadati (Fake replies) i ide kroz PromptBuilder sa kartom lika" do
    fake = Ai::Providers::Fake.new(replies: [ "ok but what's your playlist 😏" ])
    Ai.with_provider(fake) do
      Chat::SendMessage.call(user: user, conversation: conversation, body: "music?")
      CharacterReplyJob.drain
    end
    expect(conversation.messages.from_character.last.body).to eq "ok but what's your playlist 😏"
    system = fake.calls.first[:messages].first
    expect(system[:role]).to eq "system"
    expect(system[:content]).to include("You are #{match.character.name}")
    expect(system[:content]).to include("sarcastic")
    expect(system[:content]).to include("NEVER ask the user to buy")
  end

  # A9 — treće lice 404, brojčani ID 404
  it "chat vidi samo vlasnik; tuđ token i brojčani ID daju 404" do
    login_as(user)
    get "/chat/#{conversation.token}"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(match.character.name)

    get "/chat/#{conversation.id}"
    expect(response).to have_http_status(:not_found)

    intruder = create(:user)
    login_as(intruder)
    get "/chat/#{conversation.token}"
    expect(response).to have_http_status(:not_found)
    post "/chat/#{conversation.token}/messages", params: { body: "hi" }
    expect(response).to have_http_status(:not_found)
  end

  # A10 — dnevni limit plana: free 20; Plus 250
  it "dnevni limit plana zaustavlja poruke; Plus ima veći" do
    UsageDay.bump!(user, messages: Plan.free.daily_message_limit)
    result = Chat::SendMessage.call(user: user, conversation: conversation, body: "one more")
    expect(result.ok?).to be false
    expect(result.error).to eq :daily_limit
    expect(CharacterReplyJob.jobs).to be_empty

    login_as(user)
    post "/chat/#{conversation.token}/messages", params: { body: "one more" }, headers: turbo
    expect(response).to have_http_status(:unprocessable_entity)
    expect(response.body).to include("used today")

    Subscription.grant!(user: user, plan: Plan.plus, days: 30)
    expect(Chat::SendMessage.call(user: user, conversation: conversation, body: "now?").ok?).to be true
  end

  it "prazna i predugačka poruka se odbijaju bez upisa" do
    expect(Chat::SendMessage.call(user: user, conversation: conversation, body: "   ").error).to eq :blank
    expect(Chat::SendMessage.call(user: user, conversation: conversation, body: "x" * 501).error).to eq :too_long
    expect(conversation.messages.story.count).to eq 0
  end

  # A11 — zatvoren chat (eliminacija): read-only, poruka odbijena, job ne ide
  it "posle eliminacije chat je read-only" do
    match.update!(status: :read_only)
    result = Chat::SendMessage.call(user: user, conversation: conversation, body: "still there?")
    expect(result.error).to eq :chat_closed
    login_as(user)
    get "/chat/#{conversation.token}"
    expect(response.body).to include("read-only")
    expect(response.body).not_to include("id=\"composer\"")
  end

  it "job preskače odgovor ako je chat u međuvremenu zatvoren ili lik već odgovorio" do
    Chat::SendMessage.call(user: user, conversation: conversation, body: "hey")
    match.update!(status: :read_only)
    expect { CharacterReplyJob.drain }.not_to change { conversation.messages.count }

    match.update!(status: :active)
    Chat::SendMessage.call(user: user, conversation: conversation, body: "hey again")
    CharacterReplyJob.drain
    expect(conversation.messages.from_character.count).to eq 1
    # ponovno izvršavanje istog joba (retry) ne pravi drugi odgovor
    CharacterReplyJob.new.perform(conversation.id, conversation.messages.from_user.last.id)
    expect(conversation.messages.from_character.count).to eq 1
  end

  # A35 — obaveštenje „nije čovek": na početku chata i ponovo posle 3 h razgovora (zakoni NY/CA o companion aplikacijama)
  it "chat počinje obaveštenjem da je lik AI, a obaveštenje se ponavlja posle 3 sata" do
    first = conversation.messages.first
    expect(first).to be_notice
    expect(first.body).to include("is an AI character")
    expect(first.provider).to eq Chat::Disclosure::PROVIDER

    Chat::SendMessage.call(user: user, conversation: conversation, body: "hey")
    CharacterReplyJob.drain
    expect(conversation.messages.where(provider: Chat::Disclosure::PROVIDER).count).to eq 1   # sveže, ne ponavlja se

    travel_to 4.hours.from_now do
      Chat::SendMessage.call(user: user, conversation: conversation, body: "still here?")
      CharacterReplyJob.drain
      expect(conversation.messages.where(provider: Chat::Disclosure::PROVIDER).count).to eq 2
      expect(conversation.messages.story.last).to be_character   # odgovor ide POSLE obaveštenja
    end
  end

  # A36 — trka: poruka poslata dok model generiše prethodni odgovor dobija svoj odgovor; dupli job ne odgovara dvaput
  it "poruka poslata usred generisanja dobija svoj odgovor, a ponovljen job ne pravi dupli" do
    Chat::SendMessage.call(user: user, conversation: conversation, body: "first")
    first_id = conversation.messages.from_user.last.id
    # odgovor na prvu je generisan PRE nego što je druga stigla (replies_to_id = prva)
    conversation.messages.create!(role: :character, kind: :chat, body: "reply to first", replies_to_id: first_id, provider: "fake")
    Chat::SendMessage.call(user: user, conversation: conversation, body: "second")
    second_id = conversation.messages.from_user.last.id
    CharacterReplyJob.jobs.clear
    CharacterReplyJob.new.perform(conversation.id, first_id)    # već odgovoreno
    expect(conversation.messages.from_character.count).to eq 1
    CharacterReplyJob.new.perform(conversation.id, second_id)   # nije — odgovara
    expect(conversation.messages.from_character.count).to eq 2
    expect(conversation.messages.from_character.last.replies_to_id).to eq second_id
    CharacterReplyJob.new.perform(conversation.id, second_id)   # ponovljen job: ništa
    expect(conversation.messages.from_character.count).to eq 2
  end

  it "matches lista pokazuje poslednju poruku i stanje" do
    Chat::SendMessage.call(user: user, conversation: conversation, body: "first words")
    login_as(user)
    get "/matches"
    expect(response.body).to include("first words")
    expect(response.body).to include("/chat/#{conversation.token}")
  end
end
