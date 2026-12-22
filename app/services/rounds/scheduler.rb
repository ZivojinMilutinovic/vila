module Rounds
  # Runda = kalendarska nedelja u config.time_zone: ponedeljak 00:00 → četvrtak 12:00 (bottom 3) → nedelja 20:00
  # (eliminacija). `ensure_round!` je idempotentan: za istu nedelju vraća postojeću rundu. `next_round!` pravi rundu
  # koja počinje ODMAH (admin „Open round now" posle eliminacije u istoj nedelji) sa sledećim četvrtkom i nedeljom.
  module Scheduler
    DANGER_DAY_OFFSET = 3     # četvrtak
    DANGER_HOUR = 12
    ELIMINATION_DAY_OFFSET = 6   # nedelja
    ELIMINATION_HOUR = 20

    def self.ensure_round!(season, at: Time.current)
      monday = at.in_time_zone.beginning_of_week(:monday)
      existing = season.rounds.find_by(starts_at: monday)
      return existing if existing

      season.rounds.create!(number: next_number(season), starts_at: monday,
                            danger_at: danger_for(monday), elimination_at: elimination_for(monday))
    end

    def self.next_round!(season, at: Time.current)
      at = at.in_time_zone
      danger = danger_for(at.beginning_of_week(:monday))
      danger += 1.week if danger <= at
      elimination = elimination_for(danger.beginning_of_week(:monday))
      elimination += 1.week if elimination <= danger
      season.rounds.create!(number: next_number(season), starts_at: at, danger_at: danger, elimination_at: elimination)
    end

    def self.next_number(season)
      (season.rounds.maximum(:number) || 0) + 1
    end

    def self.danger_for(monday)
      (monday + DANGER_DAY_OFFSET.days).change(hour: DANGER_HOUR)
    end

    def self.elimination_for(monday)
      (monday + ELIMINATION_DAY_OFFSET.days).change(hour: ELIMINATION_HOUR)
    end
  end
end
