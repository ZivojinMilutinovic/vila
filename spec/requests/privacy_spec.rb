require "rails_helper"

# Privatnost i GDPR: chat je privatan (token), admin ulazi samo sa razlogom, brisanje naloga briše sve, AI je označen.
RSpec.describe "Privatnost", type: :request do
  let(:user) { create(:user) }
  let(:match) { create(:match, user: user) }
  let(:conversation) { match.conversation }

  # A23 — brisanje naloga: poruke, matchevi, glasovi nestaju
  it "brisanje naloga briše chatove, swipe-ove, glasove i pretplate" do
    Chat::SendMessage.call(user: user, conversation: conversation, body: "secret thing")
    create(:vote, user: user, character: match.character, round: create(:round))
    Subscription.grant!(user: user, plan: Plan.plus, days: 30)
    create(:swipe, user: user, character: create(:character))
    login_as(user)
    delete "/account", params: { confirm: "nope" }
    expect(User.exists?(user.id)).to be true

    delete "/account", params: { confirm: "DELETE" }
    expect(response).to redirect_to("/")
    expect(User.exists?(user.id)).to be false
    expect(Message.where(body: "secret thing")).to be_empty
    expect(Conversation.exists?(conversation.id)).to be false
    expect(Vote.count).to eq 0
    expect(Subscription.count).to eq 0
    expect(Swipe.count).to eq 0
    expect(match.character.reload.matches_count).to eq 0
  end

  # A24 — admin čita chat samo sa razlogom; ulaz se beleži
  it "admin otvara chat samo sa upisanim razlogom" do
    Chat::SendMessage.call(user: user, conversation: conversation, body: "private words")
    admin = create(:user, :admin)
    login_as(admin)
    get "/admin/conversations/#{conversation.token}"
    expect(response.body).not_to include("private words")
    expect(response.body).to include("Reason")
    get "/admin/conversations/#{conversation.token}?reason=safety+review"
    expect(response.body).to include("private words")
    log = AuditLog.last
    expect(log.action).to eq "conversation.read"
    expect(log.reason).to eq "safety review"
    expect { AuditLog.log!(admin: admin, action: "conversation.read", target: conversation) }.to raise_error(ActiveRecord::RecordInvalid)
  end

  # A25 — AI oznaka na liku, kartici i u chatu; nema dating reči u marketingu
  it "AI bedž stoji na profilu, decku i u chatu" do
    character = create(:character, name: "Mila")
    get "/cast/#{character.id}"
    expect(response.body).to include("This is an AI character")
    expect(response.body).to include("Mila is an AI character")
    login_as(user)
    get "/swipe"
    expect(response.body).to include("This is an AI character")
    get "/chat/#{conversation.token}"
    expect(response.body).to include("This is an AI character")
  end

  it "nacrt i povučen lik nemaju javnu stranu; eliminisana ima" do
    get "/cast/#{create(:character, :draft).id}"
    expect(response).to have_http_status(:not_found)
    get "/cast/#{create(:character, status: :retired).id}"
    expect(response).to have_http_status(:not_found)
    get "/cast/#{create(:character, :eliminated).id}"
    expect(response).to have_http_status(:ok)
  end

  it "Sentry maskira email adrese u porukama grešaka" do
    expect(SentryScrub.text("Key (email)=(a@b.com) already exists")).to eq "Key (email)=([email]) already exists"
  end

  it "parametri sa sadržajem poruka i emailom se filtriraju iz loga" do
    filter = ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)
    filtered = filter.filter(body: "my secret", email: "a@b.com", nickname: "Zed", character_id: "5")
    expect(filtered[:body]).to eq "[FILTERED]"
    expect(filtered[:email]).to eq "[FILTERED]"
    expect(filtered[:nickname]).to eq "[FILTERED]"
    expect(filtered[:character_id]).to eq "5"
  end
end
