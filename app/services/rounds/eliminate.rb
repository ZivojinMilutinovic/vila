module Rounds
  # Nedelja 20:00: ispadaju najslabije po glasovima (round.eliminations_count), ali SAMO iz objavljenog bottom 3 kad je
  # opasnost objavljena (status danger) — glasanje traje i posle četvrtka, pa bi inače mogao da ispadne neko ko nije
  # bio u opasnosti (nalaz 07.10.2026). Bez objave (runda još `open`) kandidati su svi bez imuniteta.
  # Rezultat svake takmičarke se upisuje (RoundResult), eliminisanoj se zatvaraju chatovi (read_only ili alumni), ostale
  # iz danger vraćaju u active, runda se zatvara. Idempotentno: zatvorena runda se ne eliminiše dvaput.
  class Eliminate
    def self.call(round = Round.current)
      return [] unless round&.live?

      counts = round.vote_counts
      contestants = Character.in_show.approved.to_a
      immune, rest = contestants.partition { |c| c.immune_in?(round) }
      eligible = round.danger? ? rest.select(&:danger?) : rest
      ranked = eligible.sort_by { |c| [ counts.fetch(c.id, 0), c.entered_round_id.to_i, c.id ] }
      eliminated = ranked.first(max_eliminations(round, contestants.size))
      survivors = rest - eliminated

      Round.transaction do
        immune.each { |c| record(round, c, counts, :immune) }
        survivors.each do |c|
          record(round, c, counts, c.danger? ? :danger : :survived)
          c.update!(status: :active) if c.danger?
        end
        eliminated.each do |c|
          record(round, c, counts, :eliminated)
          c.eliminate!(round)
          close_matches(c)
        end
        round.update!(status: :closed)
      end
      eliminated.each { Analytics::Track.elimination }
      eliminated
    end

    # Vila se nikad ne prazni: bar jedna takmičarka ostaje, i kad je eliminations_count veći od onoga što vila može da
    # izgubi (prva runda sezone sa dve takmičarke: ispada jedna, ne obe — prvi rspec prolaz, 07.10.2026; A37)
    def self.max_eliminations(round, contestants_count)
      [ [ round.eliminations_count, contestants_count - 1 ].min, 0 ].max
    end

    def self.record(round, character, counts, outcome)
      RoundResult.create!(round: round, character: character, votes_count: counts.fetch(character.id, 0), outcome: outcome)
    end

    # Svaki otvoren chat sa eliminisanom: sistemska poruka (i u otvoren ekran, broadcast) + read_only ili alumni;
    # waiting match ide u read_only (Match#close_after_elimination!). Već zatvoreni (ended/read_only) se ne diraju.
    def self.close_matches(character)
      character.matches.where(status: %i[active waiting]).includes(:user, :conversation).find_each do |match|
        match.close_after_elimination!
        conversation = match.conversation
        next unless conversation

        body = match.alumni? ? "#{character.name} left the villa — but she wants to keep talking to you. This chat stays open, outside the show." \
                             : "#{character.name} was eliminated. This chat is now read-only."
        notice = conversation.messages.create!(role: :system, kind: :notice, body: body, provider: "show")
        Chat::Broadcast.message(notice)
      end
    end
  end
end
