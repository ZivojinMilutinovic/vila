# Ulaz u LLM sloj. Jedino mesto koje zna KOJI provajder radi:
#  - test: UVEK Fake (nijedan spec ne sme da izađe na mrežu — webmock to i brani);
#  - development bez AI_API_KEY: Fake (deterministični odgovori, nula troška);
#  - sa AI_API_KEY: OpenAI-kompatibilan API (OpenRouter podrazumevano) — v. Ai::Providers::OpenaiCompatible.
# Specovi mogu da podmetnu svoj provajder: `Ai.with_provider(Ai::Providers::Fake.new(replies: [...])) { ... }`.
module Ai
  class Error < StandardError; end
  class ProviderError < Error; end

  Completion = Struct.new(:content, :prompt_tokens, :completion_tokens, :model, keyword_init: true)

  class << self
    def provider
      Thread.current[:ai_provider_override] || default_provider
    end

    def with_provider(provider)
      previous = Thread.current[:ai_provider_override]
      Thread.current[:ai_provider_override] = provider
      yield
    ensure
      Thread.current[:ai_provider_override] = previous
    end

    def live?
      !Rails.env.test? && ENV["AI_API_KEY"].present?
    end

    private

    def default_provider
      live? ? Providers::OpenaiCompatible.new : Providers::Fake.new
    end
  end
end
