class Season < ApplicationRecord
  has_many :rounds, dependent: :destroy
  has_many :characters, dependent: :nullify

  enum :status, { draft: 0, active: 1, finished: 2 }

  validates :number, :name, presence: true
  validates :number, uniqueness: true
  validates :language, presence: true

  # Jedna aktivna sezona u svakom trenutku (show ima jedan cast)
  def self.current
    active.order(number: :desc).first
  end

  def activate!
    transaction do
      # Season.statuses — `statuses` je metoda KLASE; iz instance je NameError (prvi rspec prolaz, 07.10.2026)
      Season.active.where.not(id: id).update_all(status: Season.statuses[:finished], updated_at: Time.current)
      update!(status: :active, starts_on: starts_on || Date.current)
    end
  end

  def current_round
    rounds.where(status: %i[open danger]).order(number: :desc).first
  end
end
