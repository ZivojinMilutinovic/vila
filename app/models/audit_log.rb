class AuditLog < ApplicationRecord
  belongs_to :admin, class_name: "User"
  belongs_to :target, polymorphic: true, optional: true

  validates :action, presence: true
  # Čitanje tuđeg chata NIKAD bez upisanog razloga (GDPR higijena, kao u odvlasnika)
  validates :reason, presence: true, if: -> { action == "conversation.read" }

  def self.log!(admin:, action:, target: nil, reason: nil, metadata: {})
    create!(admin: admin, action: action, target: target, reason: reason, metadata: metadata)
  end
end
