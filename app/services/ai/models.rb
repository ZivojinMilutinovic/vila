module Ai
  # Koji model za koji razgovor: jeftin model podrazumevano, skuplji SAMO za top likove kad korisnik ima plan
  # koji to pokriva (kontrola troška, pravilo #1). Ručni `model_override` na liku pobeđuje sve.
  module Models
    DEFAULT_STANDARD = "openai/gpt-4o-mini".freeze
    DEFAULT_TOP = "anthropic/claude-haiku-5.5".freeze   # OpenRouter ID sa tačkom; claude-3.5-haiku je penzionisan 19.02.2026

    def self.standard
      ENV["AI_MODEL_STANDARD"].presence || DEFAULT_STANDARD
    end

    def self.top
      ENV["AI_MODEL_TOP"].presence || DEFAULT_TOP
    end

    def self.for(character, user)
      return character.model_override if character.model_override.present?

      character.top? && user.plan.top_tier_access ? top : standard
    end
  end
end
