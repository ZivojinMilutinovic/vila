# Veza korisnik–lik posle uspešnog swipe-a. Chat živi u Conversation (token u URL-u).
# active: chat otvoren · waiting: match postoji, ali je korisnik na limitu aktivnih chatova (upsell) ·
# ended: lik prekinula (ponašanje) · read_only: lik eliminisana, čitanje samo · alumni: „dala ti je broj" (pretplatnik + visok afinitet)
class Match < ApplicationRecord
  ALUMNI_AFFINITY = 40
  AFFINITY_MAX = 100

  belongs_to :user
  belongs_to :character, counter_cache: :matches_count
  has_one :conversation, dependent: :destroy

  enum :status, { active: 0, waiting: 1, ended: 2, read_only: 3, alumni: 4 }

  validates :character_id, uniqueness: { scope: :user_id }

  scope :chat_open, -> { where(status: %i[active alumni]) }
  scope :listed, -> { where.not(status: :ended) }

  # Mesto se oslobodilo (active -> bilo šta drugo): najstariji waiting match istog korisnika ulazi (Matches::Promote).
  # after_commit: i kad se status menja unutar veće transakcije (eliminacija), promocija ide tek posle commit-a.
  # on: :update — pri PRAVLJENJU je status_before_last_save podrazumevana vrednost kolone ("active"), pa je match
  # napravljen odmah kao waiting „oslobađao mesto" i puštao sam sebe (prvi rspec prolaz, 07.10.2026; A19)
  after_commit :promote_waiting, on: :update, if: -> { saved_change_to_status? && status_before_last_save == "active" && !active? }

  def chat_open?
    active? || alumni?
  end

  def ensure_conversation!
    conversation || create_conversation!
  end

  # Korisnik zatvara chat („Close one, or get Plus"): oslobađa mesto, nestaje iz liste
  def close_by_user!
    update!(status: :ended, ended_reason: "closed_by_user")
  end

  def bump_affinity!(by = 1)
    update_columns(affinity: [ affinity + by, AFFINITY_MAX ].min, updated_at: Time.current)
  end

  # Posle eliminacije lika: pretplatnik sa visokim afinitetom nastavlja kao alumni, ostali samo čitaju.
  # Samo AKTIVAN chat može u alumni — waiting match (nikad nisu pisali) ide u read_only (nalaz 07.10.2026).
  def close_after_elimination!
    if active? && user.plan.alumni_access && affinity >= ALUMNI_AFFINITY
      update!(status: :alumni)
    else
      update!(status: :read_only, ended_reason: "eliminated")
    end
  end

  private

  def promote_waiting
    Matches::Promote.call(user)
  rescue StandardError => e
    Rails.error.report(e, handled: true, context: { match_id: id })
  end
end
