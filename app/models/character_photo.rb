# Slika lika. kind: profile (javne, na kartici i profilu) · unlockable (selfiji koje kasnije prodajemo kreditima) ·
# story (materijal za „priče" i klipove). Svaka prolazi čoveka pre objave (approved_at) — punoletan izgled, SFW.
class CharacterPhoto < ApplicationRecord
  belongs_to :character
  has_one_attached :image

  enum :kind, { profile: 0, unlockable: 1, story: 2 }

  validates :kind, presence: true
  validates :position, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  scope :approved, -> { where.not(approved_at: nil) }
  scope :pending, -> { where(approved_at: nil) }

  def approved?
    approved_at.present?
  end
end
