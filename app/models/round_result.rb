class RoundResult < ApplicationRecord
  belongs_to :round
  belongs_to :character

  enum :outcome, { survived: 0, danger: 1, eliminated: 2, immune: 3 }

  validates :character_id, uniqueness: { scope: :round_id }
end
