class User < ApplicationRecord
  has_secure_password validations: false   # lozinka postoji samo za email naloge (Google nalog je bez nje)

  has_many :swipes, dependent: :destroy
  has_many :matches, dependent: :destroy
  has_many :conversations, through: :matches
  has_many :votes, dependent: :destroy
  has_many :subscriptions, dependent: :destroy
  has_many :usage_days, dependent: :destroy
  has_many :safety_events, dependent: :destroy

  enum :role,   { member: 0, admin: 9 }
  # restricted: chat ugašen (npr. izjava da je maloletan — SafetyEvent), pregled čoveka; banned: ne može da se prijavi
  enum :status, { active: 0, restricted: 1, banned: 2 }

  NICKNAME_MAX = 24

  normalizes :email, with: ->(value) { value.to_s.strip.downcase }
  normalizes :nickname, with: ->(value) { value.to_s.strip.presence }

  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 8, maximum: 72 }, allow_nil: true   # bcrypt seče posle 72 bajta
  validates :nickname, length: { maximum: NICKNAME_MAX }, allow_nil: true

  # Reset lozinke — token vezan za password_salt: istekne za 2 h I postaje nevažeći čim se lozinka promeni.
  generates_token_for :password_reset, expires_in: 2.hours do
    password_salt&.last(10)
  end

  def can_login?
    !banned?
  end

  # Nalog iz sesije — JEDNO mesto za ApplicationController#current_user (kao u odvlasnika). Ban važi ODMAH i za
  # otvorene sesije, a otisak lozinke (SessionLogin#start_session) izbacuje sesije otvorene pre promene lozinke.
  def self.for_session(session)
    user = find_by(id: session[:user_id]) if session[:user_id]
    user if user && user.can_login? && session[:auth_fp] == user.session_fingerprint
  end

  # Isti izvor kao token za reset lozinke: menja se sa svakom novom lozinkom. Nalog bez lozinke (Google) ima prazan otisak.
  def session_fingerprint
    password_salt&.last(10)
  end

  # Za ekran: nadimak, inače deo adrese pre @ (vidi ga samo korisnik)
  def display_name
    nickname.presence || email.to_s.split("@").first
  end

  # Za model (prompt, sažetak): SAMO nadimak koji je korisnik izabrao, nikad email (Politika privatnosti). nil = bez imena.
  def chat_name
    nickname.presence
  end

  # --- Kapije -------------------------------------------------------------------------------------
  def age_confirmed?
    age_confirmed_at.present?
  end

  def onboarded?
    onboarded_at.present?
  end

  # Swipe, chat i glasanje traže aktivan nalog koji je prošao 18+ kapiju i kviz
  def can_play?
    active? && age_confirmed? && onboarded?
  end

  def can_chat?
    can_play?
  end

  # Prihvatanje Uslova: VERZIJA + VREME kao dokaz (kao u odvlasnika). Ne snima — pozivalac čuva nalog.
  def accept_terms(version = Legal.terms_version, at: Time.current)
    assign_attributes(terms_version: version, terms_accepted_at: at)
  end

  # 18+ kapija: jedna radnja beleži i potvrdu punoletnosti i prihvatanje Uslova (ista rečenica na formi)
  def confirm_age_and_terms!(at: Time.current)
    accept_terms(at: at)
    self.age_confirmed_at ||= at
    save!(validate: false)
  end

  # --- Vibe (onboarding kviz) ----------------------------------------------------------------------
  def vibe_tags
    Array(vibe["tags"]).map(&:to_s)
  end

  def vibe_answers
    (vibe["answers"] || {}).to_h
  end

  # --- Plan ---------------------------------------------------------------------------------------
  def active_subscription
    subscriptions.current.order(starts_at: :desc).first
  end

  def plan
    active_subscription&.plan || Plan.free
  end

  def plus?
    !plan.free?
  end

  # --- Admin radnje -------------------------------------------------------------------------------
  # Restrikcija: chat i swipe staju, nalog može da se prijavi i vidi objašnjenje. Čovek pregleda (SafetyEvent).
  def restrict!(reason:)
    update_columns(status: User.statuses[:restricted], ban_reason: reason, updated_at: Time.current)
  end

  def unrestrict!
    update_columns(status: User.statuses[:active], ban_reason: nil, updated_at: Time.current)
  end

  def ban!(reason:)
    self.status = :banned
    self.ban_reason = reason
    save!(validate: false)
  end

  def unban!
    self.status = :active
    self.ban_reason = nil
    save!(validate: false)
  end
end
