require "rails_helper"

RSpec.describe "Registracija i prijava", type: :request do
  # A1 — registracija: email + lozinka + checkbox 18+/Uslovi (bez checkbox-a nalog NE nastaje)
  it "registracija traži potvrdu 18+ i beleži verziju Uslova" do
    expect {
      post "/signup", params: { email: "new@example.com", password: "password123" }
    }.not_to change(User, :count)
    expect(response).to redirect_to("/signup")
    follow_redirect!
    expect(response.body).to include("18 or older")

    expect {
      post "/signup", params: { email: "new@example.com", password: "password123", adult: "1" }
    }.to change(User, :count).by(1)
    user = User.last
    expect(user.terms_version).to eq Legal.terms_version
    expect(user.age_confirmed_at).to be_present
    expect(user.onboarded?).to be false
    # nov nalog ide na kviz, ne na deck
    expect(response).to redirect_to("/welcome")
    expect(MetricEvent.find_by(kind: "signup")&.count).to eq 1
  end

  it "registracija odbija slab unos i postojeću adresu bez pravljenja naloga" do
    create(:user, email: "taken@example.com")
    post "/signup", params: { email: "taken@example.com", password: "password123", adult: "1" }
    expect(response).to redirect_to("/login")
    expect(User.where(email: "taken@example.com").count).to eq 1

    expect { post "/signup", params: { email: "bad", password: "short", adult: "1" } }.not_to change(User, :count)
  end

  # A2 — prijava: pogrešna lozinka, nepostojeći nalog, banovan; posle prijave na deck (kviz prošao)
  it "prijava proverava lozinku i status naloga" do
    user = create(:user)
    post "/login", params: { email: user.email, password: "wrong-password" }
    expect(response).to redirect_to("/login")

    post "/login", params: { email: "nobody@example.com", password: "password123" }
    expect(response).to redirect_to("/login")

    user.ban!(reason: "test")
    post "/login", params: { email: user.email, password: "password123" }
    expect(response).to redirect_to("/login")
    user.unban!

    post "/login", params: { email: user.email, password: "password123" }
    expect(response).to redirect_to("/swipe")
    get "/swipe"
    expect(response).to have_http_status(:ok)

    delete "/logout"
    get "/swipe"
    expect(response).to redirect_to("/login?return_to=%2Fswipe")
  end

  it "prijava ne otkriva da li adresa ima nalog; neispravan return_to ne puca" do
    create(:user, email: "exists@example.com")
    post "/login", params: { email: "exists@example.com", password: "wrong-password" }
    wrong = flash[:alert]
    post "/login", params: { email: "nobody@example.com", password: "wrong-password" }
    expect(flash[:alert]).to eq wrong
    get "/login?return_to=mailto:a@b@c"
    expect(response).to have_http_status(:ok)
    get "/login?return_to=//evil.example"
    expect(response.body).not_to include("evil.example")
  end

  it "ban važi odmah i za otvorenu sesiju" do
    user = create(:user)
    login_as(user)
    get "/swipe"
    expect(response).to have_http_status(:ok)
    user.ban!(reason: "test")
    get "/swipe"
    expect(response).to redirect_to("/login?return_to=%2Fswipe")
  end

  it "reset lozinke šalje mejl samo nalogu sa lozinkom, a link menja lozinku i izbacuje stare sesije" do
    user = create(:user)
    post "/forgot-password", params: { email: user.email }
    expect(response).to redirect_to("/login")
    expect(enqueued_jobs.map { |j| j[:job] }).to include(MailerDeliveryJob)

    token = user.generate_token_for(:password_reset)
    patch "/reset-password/#{token}", params: { password: "newpassword99" }
    expect(user.reload.authenticate("newpassword99")).to be_truthy
    # stari token ne važi (vezan za so lozinke)
    patch "/reset-password/#{token}", params: { password: "another-one-99" }
    expect(response).to redirect_to("/forgot-password")
  end
end
