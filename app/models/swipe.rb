class Swipe < ApplicationRecord
  belongs_to :user
  belongs_to :character

  enum :direction, { pass: 0, like: 1 }

  validates :character_id, uniqueness: { scope: :user_id }
end
