# Četvrtak 12:00 (cron). Dira SAMO rundu kojoj je stiglo vreme opasnosti: runda iz admin „Open round now" ima svoj
# raspored (otvorena posle četvrtka → opasnost tek sledećeg četvrtka; A49). Admin „Announce bottom 3 now" zove
# Rounds::Danger direktno, bez ove provere.
class RoundDangerJob
  include Sidekiq::Job
  sidekiq_options queue: :low, retry: 3

  def perform
    round = Round.current
    return unless round && round.danger_at <= 1.minute.from_now

    Rounds::Danger.call(round)
  end
end
