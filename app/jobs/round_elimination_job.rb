# Nedelja 20:00 (cron). Eliminiše SAMO rundu kojoj je stiglo vreme eliminacije: runda iz admin „Open round now" otvorena
# posle četvrtka traje do SLEDEĆE nedelje — bez ove provere bi ispala već ove, bez objave bottom 3 (A49).
# Admin „Run elimination now" zove Rounds::Eliminate direktno, bez ove provere.
class RoundEliminationJob
  include Sidekiq::Job
  sidekiq_options queue: :low, retry: 3

  def perform
    round = Round.current
    return [] unless round && round.elimination_at <= 1.minute.from_now

    Rounds::Eliminate.call(round)
  end
end
