module Rounds
  # Ponedeljak: runda se otvara, odobreni novajlije (incoming) ulaze, prethodna runda (ako je još otvorena) se
  # zatvara bez eliminacije — ne eliminišemo nikad „usput".
  #
  # Imunitet novajlija važi SAMO ako vila nije prazna: u prvoj rundi sezone svi su novi, pa bi imunitet za sve
  # značio nedelju bez opasnosti i eliminacije (nalaz 07.10.2026).
  #
  # `force: true` (admin „Open round now"): runda ove nedelje je već zatvorena → nova runda počinje odmah
  # (Scheduler.next_round!); runda je već otvorena → novajlije ulaze odmah, bez čekanja ponedeljka.
  # Runda u toku čija eliminacija tek dolazi ostaje tekuća i za cron (`live_round`) — ponedeljak u nju samo uvodi novajlije.
  class Open
    Outcome = Struct.new(:round, :entered, keyword_init: true)

    def self.call(season: Season.current, at: Time.current, force: false)
      outcome = call_with_outcome(season: season, at: at, force: force)
      outcome&.round
    end

    def self.call_with_outcome(season: Season.current, at: Time.current, force: false)
      return unless season

      live = live_round(season, at: at)
      round = live || Scheduler.ensure_round!(season, at: at)
      if round.closed?
        return Outcome.new(round: round, entered: []) unless force

        round = Scheduler.next_round!(season, at: at)
      end

      entered = []
      Round.transaction do
        if round.upcoming?
          season.rounds.live.where.not(id: round.id).update_all(status: Round.statuses[:closed], updated_at: Time.current)
          round.update!(status: :open)
          entered = intake!(round, season)
        elsif round.live? && (force || live)
          entered = intake!(round, season)
        end
      end
      Outcome.new(round: round, entered: entered)
    end

    # Runda u toku čija eliminacija tek dolazi JE tekuća runda, ma kad da je počela (Scheduler.ensure_round! traži po
    # ponedeljku, a runda iz next_round! počinje bilo kad):
    #  - force (admin): drugi klik ulazi u rundu koju je prvi otvorio, ne pravi još jednu (prvi rspec prolaz, A38);
    #  - cron u ponedeljak: runda koju je admin otvorio posle nedeljne eliminacije traje do SVOJE eliminacije — inače bi
    #    je ponedeljak zatvorio posle par sati i napravio duplikat (novajlije bi izgubile imunitet vezan za nju); novajlije
    #    odobrene u međuvremenu ulaze u nju (A49).
    # Runda kojoj je eliminacija prošla, a nije eliminisana (job pao), nije „u toku": nova runda je zatvara bez eliminacije.
    def self.live_round(season, at:)
      live = season.current_round
      live if live && live.elimination_at > at
    end

    def self.intake!(round, season)
      immune = Character.in_show.approved.exists?
      Character.incoming.approved.where(season_id: [ nil, season.id ]).find_each.map do |character|
        character.update!(status: :active, season: season, entered_round_id: round.id,
                          immune_round_id: (immune ? round.id : nil))
        character
      end
    end
  end
end
