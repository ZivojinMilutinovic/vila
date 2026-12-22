class Conversation < ApplicationRecord
  belongs_to :match
  has_many :messages, -> { order(:created_at, :id) }, dependent: :destroy
  has_one :memory, dependent: :destroy
  has_many :safety_events, dependent: :nullify

  # Privatan resurs u URL-u nosi token (pravilo #8 iz odvlasnika): /chat/<token>, ne /chat/<id>
  has_secure_token :token, length: 24

  delegate :user, :character, to: :match

  # Prvo što korisnik vidi u chatu: obaveštenje da je lik AI (Chat::Disclosure)
  after_create { Chat::Disclosure.create!(self) }

  def to_param
    token
  end

  def self.for_user(user)
    joins(:match).where(matches: { user_id: user.id })
  end

  # Poslednjih N poruka za prompt (bez bezbednosnih i sistemskih — one nisu deo priče)
  def recent_messages(limit = Ai::PromptBuilder::HISTORY)
    messages.where(kind: %i[chat opener]).last(limit)
  end
end
