module Analytics
  # Metrike levka: dnevni zbir po vrsti događaja i nekoliko dimenzija sa ZATVORENIM skupom vrednosti, u našoj bazi.
  # Beleži se KOLIKO, nikad KO: bez korisnika, IP adrese, kolačića i trećih strana. Greška pri upisu se prijavi i
  # proguta — metrika nikad ne sme da obori zahtev. (Isti obrazac kao odvlasnika.)
  class Track
    SCHEMA = {
      "signup" => %w[source],            # organic / google
      "swipe" => %w[direction result],   # like|pass × match|no_match
      "match" => %w[plan],
      "message" => %w[plan role],        # user|character
      "vote" => [],
      "elimination" => [],
      "subscription" => %w[plan source]
    }.freeze
    SOURCES = %w[organic google].freeze
    DIRECTIONS = %w[like pass].freeze
    RESULTS = %w[match no_match].freeze
    ROLES = %w[user character].freeze

    def self.call(kind, day: Date.current, **dims)
      kind = kind.to_s
      allowed = SCHEMA.fetch(kind)
      clean = dims.transform_keys(&:to_s).slice(*allowed).compact.transform_values(&:to_s).sort.to_h
      MetricEvent.upsert({ kind: kind, day: day, dimensions: clean, count: 1 },
                         unique_by: %i[kind day dimensions],
                         on_duplicate: Arel.sql("count = metric_events.count + 1"))
      true
    rescue StandardError => e
      Rails.error.report(e, handled: true, context: { metric: kind })
      false
    end

    def self.signup(source)
      call(:signup, source: SOURCES.include?(source.to_s) ? source : "organic")
    end

    def self.swipe(direction:, result:)
      call(:swipe, direction: direction, result: result) if DIRECTIONS.include?(direction.to_s) && RESULTS.include?(result.to_s)
    end

    def self.match(plan:)
      call(:match, plan: plan_key(plan))
    end

    def self.message(plan:, role:)
      call(:message, plan: plan_key(plan), role: role) if ROLES.include?(role.to_s)
    end

    def self.vote
      call(:vote)
    end

    def self.elimination
      call(:elimination)
    end

    def self.subscription(plan:, source:)
      call(:subscription, plan: plan_key(plan), source: source)
    end

    def self.plan_key(plan)
      Plan::DEFAULTS.key?(plan.to_s) ? plan.to_s : "other"
    end
  end
end
