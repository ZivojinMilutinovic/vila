# Entitlement sloj: šta koji plan sme. Provajder naplate (Paddle / Google Play / App Store) dolazi kasnije kao
# adapter koji pravi Subscription — nijedan kontroler ne zna za njega. U MVP-u plan dodeljuje admin ručno.
class Plan < ApplicationRecord
  FREE_KEY = "free".freeze
  PLUS_KEY = "plus".freeze

  # Jedan izvor istine za podrazumevane planove (seeds, specovi, `ensure_defaults!`). Limiti iz plana:
  # besplatno 20 poruka/dan i 3 aktivna chata; Plus 250/dan, pamćenje, top likovi, alumni, druga šansa.
  DEFAULTS = {
    FREE_KEY => { name: "Free", daily_message_limit: 20, max_active_chats: 3, memory: false,
                  top_tier_access: false, alumni_access: false, second_chance: false, price_cents: 0, position: 0 },
    PLUS_KEY => { name: "Plus", daily_message_limit: 250, max_active_chats: 20, memory: true,
                  top_tier_access: true, alumni_access: true, second_chance: true, price_cents: 899, position: 1 }
  }.freeze

  has_many :subscriptions, dependent: :restrict_with_error

  validates :key, :name, presence: true
  validates :key, uniqueness: true
  validates :daily_message_limit, :max_active_chats, numericality: { greater_than_or_equal_to: 0 }

  # Idempotentno: pravi planove koji fale, postojeće NE prepisuje (admin sme da menja limite u bazi)
  def self.ensure_defaults!
    DEFAULTS.each do |key, attrs|
      find_or_create_by!(key: key) { |plan| plan.assign_attributes(attrs) }
    end
  end

  def self.free
    find_by(key: FREE_KEY) || (ensure_defaults! && find_by!(key: FREE_KEY))
  end

  def self.plus
    find_by(key: PLUS_KEY) || (ensure_defaults! && find_by!(key: PLUS_KEY))
  end

  def free?
    key == FREE_KEY
  end

  def price
    price_cents / 100.0
  end
end
