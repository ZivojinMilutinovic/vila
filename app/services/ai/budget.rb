module Ai
  # Globalni dnevni plafon troška chata (AI_DAILY_BUDGET_CENTS; 0 ili prazno = bez plafona). Kad se probije,
  # Chat::SendMessage odbija nove poruke do ponoći — aplikacija radi, samo chat „pauzira". Sabira se STVARAN
  # trošak iz usage_days (upisuje ga Ai::Reply posle svakog odgovora).
  module Budget
    DEFAULT_CENTS = 2000

    # Prazan ključ (`AI_DAILY_BUDGET_CENTS=`) = podrazumevano, ne „bez plafona" — bez plafona je samo izričita 0
    def self.limit_cents
      value = ENV["AI_DAILY_BUDGET_CENTS"].presence
      value.nil? ? DEFAULT_CENTS : value.to_i
    end

    def self.spent_cents(day = Date.current)
      UsageDay.where(day: day).sum(:cost_cents)
    end

    def self.exhausted?(day = Date.current)
      limit = limit_cents
      limit.positive? && spent_cents(day) >= limit
    end

    def self.remaining_cents(day = Date.current)
      limit = limit_cents
      limit.positive? ? [ limit - spent_cents(day), 0 ].max : nil
    end
  end
end
