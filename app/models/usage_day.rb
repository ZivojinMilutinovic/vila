# Dnevni zbir po korisniku: koliko je poruka POSLAO (limit plana) i koliko su njegovi odgovori KOŠTALI
# (tokeni i centi). Globalni dnevni plafon (Ai::Budget) sabira cost_cents preko svih korisnika.
class UsageDay < ApplicationRecord
  belongs_to :user

  validates :day, presence: true
  validates :day, uniqueness: { scope: :user_id }

  # Atomičan inkrement (upsert): dva paralelna odgovora ne gube brojanje
  def self.bump!(user, day: Date.current, messages: 0, prompt_tokens: 0, completion_tokens: 0, cost_cents: 0)
    now = Time.current
    upsert({ user_id: user.id, day: day, messages_count: messages, prompt_tokens: prompt_tokens,
             completion_tokens: completion_tokens, cost_cents: cost_cents, created_at: now, updated_at: now },
           unique_by: %i[user_id day],
           on_duplicate: Arel.sql(<<~SQL.squish))
             messages_count = usage_days.messages_count + EXCLUDED.messages_count,
             prompt_tokens = usage_days.prompt_tokens + EXCLUDED.prompt_tokens,
             completion_tokens = usage_days.completion_tokens + EXCLUDED.completion_tokens,
             cost_cents = usage_days.cost_cents + EXCLUDED.cost_cents,
             updated_at = EXCLUDED.updated_at
           SQL
    true
  end

  def self.for(user, day = Date.current)
    find_by(user_id: user.id, day: day)
  end
end
