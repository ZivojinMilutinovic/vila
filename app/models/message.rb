# Poruka u chatu. role: user / character / system. kind: chat · opener (prva poruka lika posle match-a) ·
# safety (van uloge: resursi posle krizne izjave) · notice (sistemsko obaveštenje: eliminacija, limit).
# Svaka poruka lika nosi tokene i cenu (pravilo #1: trošak se meri po poruci, ne procenjuje).
class Message < ApplicationRecord
  MAX_LENGTH = 500

  belongs_to :conversation

  enum :role, { user: 0, character: 1, system: 2 }, scopes: false
  enum :kind, { chat: 0, opener: 1, safety: 2, notice: 3 }

  validates :body, presence: true, length: { maximum: 4000 }

  scope :from_user, -> { where(role: roles[:user]) }
  scope :from_character, -> { where(role: roles[:character]) }
  scope :story, -> { where(kind: %i[chat opener]) }

  def by_character?
    character?
  end
end
