# Jedna nedelja showa: ponedeljak 00:00 otvaranje, četvrtak 12:00 „bottom 3", nedelja 20:00 eliminacija.
# Vremena su u config.time_zone (Belgrade) — Rounds::Scheduler ih računa, cron (sidekiq_schedule.yml) ih pogađa.
class Round < ApplicationRecord
  belongs_to :season
  has_many :votes, dependent: :destroy
  has_many :round_results, dependent: :destroy

  enum :status, { upcoming: 0, open: 1, danger: 2, closed: 3 }

  validates :number, :starts_at, :danger_at, :elimination_at, presence: true
  validates :number, uniqueness: { scope: :season_id }
  validates :eliminations_count, numericality: { greater_than_or_equal_to: 0 }

  scope :live, -> { where(status: %i[open danger]) }

  def self.current
    live.order(starts_at: :desc).first
  end

  def live?
    open? || danger?
  end

  # { character_id => broj glasova } u ovoj rundi
  def vote_counts
    votes.group(:character_id).count
  end

  def votes_for(character)
    vote_counts.fetch(character.id, 0)
  end

  def danger_announced?
    danger? || closed?
  end
end
