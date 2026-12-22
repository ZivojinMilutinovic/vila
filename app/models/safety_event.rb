# Događaj za pregled čoveka: krizna izjava (lik izašao iz uloge i dao resurse), izjava o maloletnosti
# (nalog ograničen), prijava zloupotrebe. Tekst se NE kopira — pokazuje na poruku (message_id).
class SafetyEvent < ApplicationRecord
  belongs_to :user
  belongs_to :conversation, optional: true

  enum :kind, { crisis: 0, minor: 1, abuse: 2 }

  scope :pending, -> { where(reviewed_at: nil).order(created_at: :desc) }

  def message
    Message.find_by(id: message_id) if message_id
  end
end
