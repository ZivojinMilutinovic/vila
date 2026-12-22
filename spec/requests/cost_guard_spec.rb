require "rails_helper"

# PRAVILO #1 OVOG PROJEKTA: trošak modela je izmeren po poruci i ograničen dnevnim plafonom. Ovaj spec ne sme da padne.
RSpec.describe "Kontrola troška modela", type: :request do
  let(:user) { create(:user) }
  let(:match) { create(:match, user: user) }
  let(:conversation) { match.conversation }

  def with_budget(cents)
    stub_const("ENV", ENV.to_h.merge("AI_DAILY_BUDGET_CENTS" => cents.to_s))
    yield
  end

  it "Ai::Pricing računa cente po modelu, nepoznat model dobija konzervativnu cenu" do
    mini = Ai::Pricing.cost_cents("openai/gpt-4o-mini", 1_000_000, 1_000_000)
    expect(mini).to eq BigDecimal("75")           # (0.15 + 0.60) $ = 75 c
    unknown = Ai::Pricing.cost_cents("some/unknown-model", 1_000_000, 0)
    expect(unknown).to eq BigDecimal("50")
    expect(Ai::Pricing.cost_cents("openai/gpt-4o-mini", 0, 0)).to eq 0
  end

  # A12 — globalni dnevni plafon: kad je probijen, chat staje (poruka se ne upisuje), aplikacija radi
  it "probijen dnevni budžet zaustavlja nove poruke do ponoći" do
    with_budget(1) do
      UsageDay.bump!(create(:user), cost_cents: 1)   # neko drugi je već potrošio ceo budžet
      expect(Ai::Budget.exhausted?).to be true
      expect(Ai::Budget.remaining_cents).to eq 0
      result = Chat::SendMessage.call(user: user, conversation: conversation, body: "hello?")
      expect(result.ok?).to be false
      expect(result.error).to eq :budget
      expect(conversation.messages.from_user.count).to eq 0   # chat ima samo obaveštenje „AI" (Chat::Disclosure)

      login_as(user)
      get "/chat/#{conversation.token}"
      expect(response).to have_http_status(:ok)   # sajt radi, samo chat čeka
    end
  end

  it "budžet 0 znači bez plafona; novi dan počinje od nule" do
    with_budget(0) do
      UsageDay.bump!(create(:user), cost_cents: 100_000)
      expect(Ai::Budget.exhausted?).to be false
      expect(Ai::Budget.remaining_cents).to be_nil
    end
    # Sutradan: 100_000 c od gore (i 100 c upisanih „juče") pripadaju prethodnom danu — plafon kreće od nule.
    # Bez `travel` su se današnjih 100_000 c iz prvog bloka računali i ovde (prvi rspec prolaz, 07.10.2026).
    travel 1.day do
      with_budget(50) do
        UsageDay.bump!(create(:user), day: Date.yesterday, cost_cents: 100)
        expect(Ai::Budget.exhausted?).to be false
        expect(Ai::Budget.remaining_cents).to eq 50
      end
    end
  end

  it "prazan AI_DAILY_BUDGET_CENTS znači podrazumevano, ne bez plafona" do
    stub_const("ENV", ENV.to_h.merge("AI_DAILY_BUDGET_CENTS" => ""))
    expect(Ai::Budget.limit_cents).to eq Ai::Budget::DEFAULT_CENTS
  end

  it "plafon važi i za prvu poruku lika i za sažetak, ne samo za odgovore" do
    with_budget(1) do
      UsageDay.bump!(create(:user), cost_cents: 1)
      conversation   # match + chat postoje
      CharacterOpenerJob.new.perform(conversation.id)
      expect(conversation.messages.from_character).to be_empty
      Subscription.grant!(user: user, plan: Plan.plus, days: 30)
      20.times { |i| conversation.messages.create!(role: :user, kind: :chat, body: "m#{i}") }
      MemorySummarizeJob.new.perform(conversation.id)
      expect(conversation.reload.memory).to be_nil
    end
  end

  it "svaki odgovor lika nosi tokene i cenu; UsageDay sabira atomično" do
    Chat::SendMessage.call(user: user, conversation: conversation, body: "hi")
    CharacterReplyJob.drain
    Chat::SendMessage.call(user: user, conversation: conversation, body: "and again")
    CharacterReplyJob.drain
    replies = conversation.messages.from_character
    expect(replies.count).to eq 2
    expect(replies.sum(:cost_cents)).to eq UsageDay.for(user).cost_cents
    expect(UsageDay.for(user).messages_count).to eq 2
    expect(UsageDay.where(user: user).count).to eq 1
  end

  it "Ai::Models: skuplji model samo za top lik SA planom koji to pokriva; override pobeđuje" do
    top = create(:character, :top)
    expect(Ai::Models.for(top, user)).to eq Ai::Models.standard
    Subscription.grant!(user: user, plan: Plan.plus, days: 30)
    expect(Ai::Models.for(top, user)).to eq Ai::Models.top
    expect(Ai::Models.for(create(:character), user)).to eq Ai::Models.standard
    top.update!(model_override: "x/custom")
    expect(Ai::Models.for(top, user)).to eq "x/custom"
    expect(Ai::Models::DEFAULT_TOP).to eq "anthropic/claude-haiku-5.5"   # OpenRouter ID sa tačkom
  end

  it "cena se traži pod traženim imenom modela kad provajder vrati drugo ime (bez rezervne cene)" do
    expect(Ai::Pricing.cost_cents("openai/gpt-4o-mini", 1_000_000, 0, returned_model: "openai/gpt-4o-mini:extended")).to eq BigDecimal("15")
    expect(Ai::Pricing.cost_cents("unknown/x", 1_000_000, 0, returned_model: "openai/gpt-4o-mini")).to eq BigDecimal("15")
  end

  it "u testu je provajder uvek Fake, i to i kad ENV ima ključ" do
    stub_const("ENV", ENV.to_h.merge("AI_API_KEY" => "sk-test"))
    expect(Ai.provider).to be_a(Ai::Providers::Fake)
    expect(Ai.live?).to be false
  end
end
