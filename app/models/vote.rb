# Jedan besplatan glas „sačuvaj" dnevno po korisniku (odluka: glasanje se nikad ne naplaćuje).
class Vote < ApplicationRecord
  belongs_to :user
  belongs_to :character
  belongs_to :round

  validates :voted_on, presence: true
  validates :voted_on, uniqueness: { scope: :user_id }

  def self.today_for(user)
    find_by(user_id: user.id, voted_on: Date.current)
  end

  # nil kad je glas za danas već dat (kontroler prikazuje poruku) — ne diže grešku
  def self.cast!(user:, character:, round:)
    return if today_for(user)

    create!(user: user, character: character, round: round, voted_on: Date.current)
  rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
    nil   # istovremeni dupli POST: drugi glas istog dana ne prolazi, bez 500
  end
end
