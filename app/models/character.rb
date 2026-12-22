# Lik u showu. `persona` je karta lika (Ai::PromptBuilder): ličnost, stil pisanja, interesi (isti rečnik kao
# Vibe::TAGS — iz njih se računa poklapanje sa korisnikom), granice i „crvene zastavice" za dramu.
class Character < ApplicationRecord
  AGE_MIN = 21   # bezbednosna margina iznad 18: lik mora nedvosmisleno da IZGLEDA i da bude odrasla osoba
  AGE_MAX = 45

  belongs_to :season, optional: true
  has_many :photos, -> { order(:kind, :position, :id) }, class_name: "CharacterPhoto", dependent: :destroy
  has_many :swipes, dependent: :destroy
  has_many :matches, dependent: :destroy
  has_many :votes, dependent: :destroy
  has_many :round_results, dependent: :destroy

  # draft: tek generisan, čeka odobrenje · incoming: odobren, ulazi sledećeg ponedeljka · active/danger: u showu ·
  # eliminated: ispao (profil ostaje javan, chat read-only ili alumni) · retired: povučen od strane admina
  enum :status, { draft: 0, incoming: 1, active: 2, danger: 3, eliminated: 4, retired: 5 }
  enum :tier,   { standard: 0, top: 1 }

  validates :name, presence: true, length: { maximum: 40 }
  validates :age, numericality: { only_integer: true, greater_than_or_equal_to: AGE_MIN, less_than_or_equal_to: AGE_MAX }
  validates :selectivity, numericality: { only_integer: true, in: 1..5 }
  validates :language, presence: true
  validates :tagline, length: { maximum: 120 }, allow_nil: true

  scope :in_show, -> { where(status: %i[active danger]) }
  scope :approved, -> { where.not(approved_at: nil) }
  # Javan profil: odobren i u showu ili već ispao (alumni). Nacrti i povučeni se ne vide.
  scope :with_public_page, -> { approved.where(status: %i[active danger eliminated]) }

  def in_show?
    active? || danger?
  end

  def approved?
    approved_at.present?
  end

  # Sme da razgovara: u showu (imunitet nije status, nego zastavica po rundi)
  def chattable?
    in_show? && approved?
  end

  def immune_in?(round)
    round.present? && immune_round_id == round.id
  end

  def interests
    Array(persona["interests"]).map(&:to_s)
  end

  def red_flags
    Array(persona["red_flags"]).map(&:to_s)
  end

  def cover_photo
    photos.detect { |p| p.profile? && p.approved? } || photos.detect(&:approved?)
  end

  def public_photos
    photos.select { |p| p.profile? && p.approved? }
  end

  # Likovi koje korisnik još nije ocenio, u showu i odobreni. Nasumičan redosled da deck ne bude isti za sve.
  # Druga šansa (plan.second_chance): like koji nije prošao vraća se u deck posle Swipes::Record::SECOND_CHANCE_AFTER,
  # a top lik koji je bio zaključan bez Plus-a odmah.
  def self.deck_for(user)
    seen = user.swipes
    if user.plan.second_chance
      retryable = user.swipes.like.where(matched: false).joins(:character)
                      .where("swipes.created_at < :t OR characters.tier = :top",
                             t: Swipes::Record::SECOND_CHANCE_AFTER.ago, top: tiers[:top])
      seen = seen.where.not(id: retryable.select(:id))
    end
    in_show.approved.where.not(id: seen.select(:character_id)).order(Arel.sql("RANDOM()"))
  end

  # Odobrenje profila traži bar jednu odobrenu profilnu sliku — lik bez slike ne sme u vilu (nalaz 07.10.2026)
  def approvable?
    photos.any? { |p| p.profile? && p.approved? }
  end

  def approve!
    unless approvable?
      errors.add(:base, "needs at least one approved profile photo")
      raise ActiveRecord::RecordInvalid.new(self)
    end

    update!(approved_at: Time.current, status: (draft? ? :incoming : status))
  end

  def eliminate!(round)
    update!(status: :eliminated, eliminated_round_id: round.id, eliminated_at: Time.current)
  end
end
