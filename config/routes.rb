require "sidekiq/web"
require "sidekiq/cron/web"

Rails.application.routes.draw do
  # www.<host> -> <host> (301). Samo u produkciji: lokalno je host "localhost", u testu "www.example.com".
  if Rails.env.production?
    constraints(host: /\Awww\./i) do
      match "(*path)", via: :all, to: redirect(status: 301) { |_params, request|
        "https://#{request.host.sub(/\Awww\./i, "")}#{request.fullpath}"
      }
    end
  end

  root "pages#home"

  # --- Auth: email + lozinka, Google. Registracija i prijava su ODVOJENE forme (greška u adresi ne sme da
  #     tiho napravi nov nalog — nalaz iz odvlasnika). ---
  get    "login",  to: "sessions#new",     as: :login
  post   "login",  to: "sessions#create"
  delete "logout", to: "sessions#destroy", as: :logout
  get    "signup", to: "registrations#new",    as: :signup
  post   "signup", to: "registrations#create"

  # Google: request faza je POST (CSRF) i presreće je OmniAuth middleware — ruta ispod postoji samo da `button_to`
  # ima gde da cilja i da radi kad ključeva nema.
  post "auth/google_oauth2",          to: "omniauth_callbacks#passthru", as: :google_auth
  get  "auth/google_oauth2/callback", to: "omniauth_callbacks#google"
  get  "auth/failure",                to: "omniauth_callbacks#failure"

  get   "forgot-password",       to: "password_resets#new",    as: :forgot_password
  post  "forgot-password",       to: "password_resets#create"
  get   "reset-password/:token", to: "password_resets#edit",   as: :reset_password
  patch "reset-password/:token", to: "password_resets#update"

  # --- Onboarding: 18+ kapija + vibe kviz (bez ovoga nema swipe-a, chata ni glasanja) ---
  get  "welcome", to: "onboarding#show",   as: :onboarding
  post "welcome", to: "onboarding#create"

  # --- Igra ---
  get  "swipe",   to: "swipes#index",  as: :swipe
  post "swipes",  to: "swipes#create", as: :swipes
  get  "matches", to: "matches#index", as: :matches
  # Privatan resurs u URL-u nosi token (pravilo #8): /chat/<token>
  get    "chat/:token",          to: "conversations#show",    as: :conversation
  delete "chat/:token",          to: "conversations#destroy"   # „Close chat": oslobađa mesto za waiting match
  post   "chat/:token/messages", to: "messages#create",       as: :conversation_messages
  get  "show",  to: "show#index",   as: :show
  post "votes", to: "votes#create", as: :votes
  get  "cast",     to: "characters#index", as: :cast
  get  "cast/:id", to: "characters#show",  as: :character

  # --- Nalog ---
  get    "account", to: "accounts#show",    as: :account
  patch  "account", to: "accounts#update"
  delete "account", to: "accounts#destroy"

  # --- Statika i pravno ---
  get "how-it-works", to: "pages#how_it_works", as: :how_it_works
  get "plus",         to: "pages#plus",         as: :plus
  get "about-ai",     to: "pages#about_ai",     as: :about_ai
  get "terms",        to: "pages#terms",        as: :terms
  get "privacy",      to: "pages#privacy",      as: :privacy
  post "csp-report",  to: "csp_reports#create"

  # --- Admin ---
  namespace :admin do
    root "dashboard#index"
    resources :characters, only: %i[index show new create edit update] do
      member do
        post :approve
        post :set_incoming
        post :retire
        post :immunity
      end
      collection { post :generate }
      resources :photos, only: %i[update destroy], controller: "character_photos"
    end
    resources :seasons, only: %i[index create] do
      member { post :activate }
    end
    resources :rounds, only: %i[index show] do
      collection do
        post :open_now
        post :danger_now
        post :eliminate_now
      end
    end
    resources :users, only: %i[index show] do
      member do
        post :grant_plan
        post :restrict
        post :unrestrict
        post :ban
        post :unban
      end
    end
    resources :safety_events, only: %i[index] do
      member { post :review }
    end
    resources :conversations, only: %i[show]
    resources :audit_logs, only: %i[index]
  end

  # Sidekiq UI — samo admini (bez admin sesije ruta ne postoji -> 404)
  constraints ->(req) { User.for_session(req.session)&.admin? } do
    mount Sidekiq::Web => "/admin/sidekiq"
  end

  get "up" => "rails/health#show", as: :rails_health_check
end
