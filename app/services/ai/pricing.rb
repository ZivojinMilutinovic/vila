module Ai
  # Cena po modelu u USD za 1M tokena [ulaz, izlaz]. Nepoznat model -> FALLBACK (konzervativno, iznad jeftinih).
  # Cene se menjaju; ovo je za računanje troška po poruci i dnevnog plafona, ne za fakturu.
  module Pricing
    USD_PER_MILLION = {
      "openai/gpt-4o-mini" => [ 0.15, 0.60 ],
      "openai/gpt-4.1-mini" => [ 0.40, 1.60 ],
      "openai/gpt-4.1-nano" => [ 0.10, 0.40 ],
      "anthropic/claude-haiku-5.5" => [ 0.10, 0.50 ],   # prompt do 100K tokena; preko toga 0.50 / 2.50
      "anthropic/claude-haiku-4.5" => [ 1.00, 5.00 ],
      "google/gemini-2.0-flash-001" => [ 0.10, 0.40 ],
      "google/gemini-2.5-flash" => [ 0.30, 2.50 ],
      "deepseek/deepseek-chat" => [ 0.27, 1.10 ],
      "meta-llama/llama-3.3-70b-instruct" => [ 0.12, 0.30 ]
    }.freeze
    FALLBACK = [ 0.50, 2.00 ].freeze

    # Vraća CENTE (BigDecimal). I Fake provajder dobija cenu po modelu — u dev-u admin tabla pokazuje
    # šta BI razgovor koštao, a specovi tako testiraju dnevni plafon bez pravog provajdera.
    # `model` je ono što smo TRAŽILI; `returned_model` ono što je provajder vratio (OpenRouter ume da doda sufiks ili
    # preusmeri) — cena se traži pod oba imena pre rezervne, da plafon ne potcenjuje trošak (nalaz 07.10.2026).
    def self.cost_cents(model, prompt_tokens, completion_tokens, returned_model: nil)
      input, output = USD_PER_MILLION[returned_model.to_s] || USD_PER_MILLION[model.to_s] || FALLBACK
      usd = (prompt_tokens.to_i * input + completion_tokens.to_i * output) / 1_000_000.0
      BigDecimal((usd * 100).round(6).to_s)
    end
  end
end
