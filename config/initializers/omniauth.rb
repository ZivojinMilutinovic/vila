# Google prijava.
#
# Provajder se registruje SAMO ako su ključevi postavljeni — bez toga aplikacija radi
# normalno, dugme se ne prikazuje (v. ApplicationHelper#google_oauth_configured?), i ništa
# ne puca u okruženju gde Google nije podešen (CI, tuđ laptop, produkcija pre ključeva).
if ENV["GOOGLE_CLIENT_ID"].present? && ENV["GOOGLE_CLIENT_SECRET"].present?
  Rails.application.config.middleware.use OmniAuth::Builder do
    provider :google_oauth2,
             ENV["GOOGLE_CLIENT_ID"],
             ENV["GOOGLE_CLIENT_SECRET"],
             scope: "openid,email,profile",
             # Uvek ponudi izbor naloga: ljudi imaju više Google naloga i tiho prijavljivanje
             # pogrešnim je najčešća zbrka kod ovakvih dugmadi.
             prompt: "select_account",
             # Ne tražimo offline pristup — nikad ne zovemo Google API u ime korisnika,
             # samo čitamo identitet pri prijavi. Manje podataka, manja odgovornost.
             access_type: "online"
  end
end

# Request faza mora da bude POST (omniauth-rails_csrf_protection) — GET link bi bio
# ranjiv na CSRF „prijavi žrtvu na napadačev nalog". Zato je dugme `button_to`, ne `link_to`.
OmniAuth.config.allowed_request_methods = [ :post ]
OmniAuth.config.silence_get_warning = true

# Neuspeh (korisnik odustao, istekao state, pogrešan redirect URI) -> naša stranica, ne 500.
OmniAuth.config.on_failure = proc { |env| OmniauthCallbacksController.action(:failure).call(env) }
