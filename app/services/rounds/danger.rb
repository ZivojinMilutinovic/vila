module Rounds
  # Četvrtak: najslabije po glasovima (bez imunih) dobijaju status danger — u chatu smeju da mole za glas.
  # Idempotentno: runda koja je već u danger ili closed se ne dira.
  class Danger
    BOTTOM = 3

    def self.call(round = Round.current)
      return unless round&.open?

      counts = round.vote_counts
      candidates = Character.in_show.approved.reject { |c| c.immune_in?(round) }
      ranked = candidates.sort_by { |c| [ counts.fetch(c.id, 0), c.entered_round_id.to_i, c.id ] }
      bottom = ranked.first(BOTTOM)
      Round.transaction do
        bottom.each { |c| c.update!(status: :danger) }
        round.update!(status: :danger)
      end
      bottom
    end
  end
end
