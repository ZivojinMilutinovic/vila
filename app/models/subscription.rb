class Subscription < ApplicationRecord
  belongs_to :user
  belongs_to :plan

  enum :status, { active: 0, cancelled: 1, expired: 2 }

  SOURCES = %w[manual paddle play app_store].freeze

  validates :source, inclusion: { in: SOURCES }
  validates :starts_at, presence: true

  # Važeća pretplata: aktivna i bez isteka ili istek u budućnosti
  scope :current, -> { active.where("ends_at IS NULL OR ends_at > ?", Time.current) }

  # Admin „Dodeli plan" (beta komplimenti) i, kasnije, webhook naplate. Stara aktivna pretplata se zatvara —
  # korisnik ima najviše jednu važeću.
  def self.grant!(user:, plan:, days: 30, source: "manual", external_id: nil)
    subscription = transaction do
      user.subscriptions.active.update_all(status: statuses[:cancelled], updated_at: Time.current)
      create!(user: user, plan: plan, source: source, external_id: external_id,
              starts_at: Time.current, ends_at: days ? days.days.from_now : nil)
    end
    # Veći limit chatova odmah pušta matcheve koji su čekali
    Matches::Promote.call(user)
    subscription
  end

  def current?
    active? && (ends_at.nil? || ends_at > Time.current)
  end
end
