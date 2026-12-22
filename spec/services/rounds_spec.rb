require "rails_helper"

RSpec.describe "Nedeljni ciklus (Rounds::*)" do
  let!(:season) { create(:season) }

  # A16 — raspored: ponedeljak 00:00, četvrtak 12:00, nedelja 20:00 u config.time_zone; idempotentno
  it "Scheduler pravi rundu za kalendarsku nedelju, jednom" do
    at = Time.zone.parse("2026-10-07 10:00")   # sreda
    round = Rounds::Scheduler.ensure_round!(season, at: at)
    expect(round.starts_at).to eq Time.zone.parse("2026-10-05 00:00")
    expect(round.danger_at).to eq Time.zone.parse("2026-10-08 12:00")
    expect(round.elimination_at).to eq Time.zone.parse("2026-10-11 20:00")
    expect(round.number).to eq 1
    expect(Rounds::Scheduler.ensure_round!(season, at: at + 2.days)).to eq round
    expect(Rounds::Scheduler.ensure_round!(season, at: at + 7.days).number).to eq 2
  end

  # A17 — otvaranje: incoming ulaze sa imunitetom (vila nije prazna), prethodna runda se zatvara
  it "Open aktivira odobrene novajlije sa imunitetom i zatvara staru rundu" do
    old = create(:round, season: season, starts_at: 2.weeks.ago.beginning_of_week(:monday))
    create(:character, name: "Veteran")   # vila nije prazna -> novajlije dobijaju imunitet
    newbie = create(:character, :incoming)
    unapproved = create(:character, :incoming, approved_at: nil)
    round = Rounds::Open.call(season: season)
    expect(round).to be_open
    expect(old.reload).to be_closed
    expect(newbie.reload).to be_active
    expect(newbie.immune_in?(round)).to be true
    expect(newbie.entered_round_id).to eq round.id
    expect(unapproved.reload).to be_incoming
    expect(Rounds::Open.call(season: season)).to eq round   # drugi put ništa
    expect(RoundOpenJob.new.perform).to eq round
  end

  # A37 — prva runda sezone: svi su novi, pa niko nema imunitet (inače nedelja bez opasnosti i eliminacije);
  # vila se nikad ne prazni — od dve ispada jedna (iako je eliminations_count 2), a poslednja ostaje
  it "Open u praznoj vili ne daje imunitet (prva runda sezone ima eliminaciju)" do
    a = create(:character, :incoming, name: "A")
    b = create(:character, :incoming, name: "B")
    round = Rounds::Open.call(season: season)
    expect(a.reload.immune_in?(round)).to be false
    expect(b.reload.immune_in?(round)).to be false
    expect(Rounds::Danger.call(round).map(&:name)).to match_array %w[A B]
    expect(Rounds::Eliminate.call(round).size).to eq 1   # ne obe
    last_round = Rounds::Open.call_with_outcome(season: season, force: true).round
    expect(Rounds::Eliminate.call(last_round)).to eq []   # poslednja u vili ostaje
    expect(Character.in_show.count).to eq 1
  end

  # A38 — admin „Open round now": posle eliminacije u istoj nedelji nova runda počinje odmah; u otvorenu rundu
  # novajlije ulaze odmah (bez čekanja ponedeljka)
  it "Open sa force pravi novu rundu posle zatvorene i uvodi novajlije u otvorenu" do
    closed = create(:round, season: season, status: :closed)
    expect(Rounds::Open.call(season: season)).to eq closed            # cron: ništa dok ne dođe ponedeljak
    outcome = Rounds::Open.call_with_outcome(season: season, force: true)
    expect(outcome.round).not_to eq closed
    expect(outcome.round).to be_open
    expect(outcome.round.number).to eq closed.number + 1
    expect(outcome.round.starts_at).to be_within(1.minute).of(Time.current)
    expect(outcome.round.danger_at).to be > Time.current
    expect(outcome.round.elimination_at).to be > outcome.round.danger_at
    expect(outcome.round.elimination_at.wday).to eq 0
    expect(outcome.round.danger_at.wday).to eq 4

    late = create(:character, :incoming, name: "Late")
    outcome2 = Rounds::Open.call_with_outcome(season: season, force: true)
    expect(outcome2.round).to eq outcome.round
    expect(outcome2.entered).to eq [ late ]
    expect(late.reload).to be_active
  end

  # A49 — runda iz „Open round now" živi po SVOM rasporedu: cron u ponedeljak je ne zatvara (nema duplikata, novajlije
  # zadržavaju imunitet) nego u nju uvodi nove novajlije, a cron opasnost/eliminacija čekaju NJEN četvrtak i nedelju
  # (ručno otvorena u petak ne ispada već ove nedelje, bez objave bottom 3)
  it "ručno otvorena runda: cron je ne zatvara u ponedeljak i ne eliminiše je pre njene nedelje" do
    travel_to Time.zone.parse("2026-10-09 15:00") do   # petak; runda ove nedelje je već eliminisana iz admina
      create(:round, season: season, status: :closed, starts_at: Time.zone.parse("2026-10-05 00:00"))
      create(:character, name: "One")
      create(:character, name: "Two")
      create(:character, :incoming, name: "Newbie")
    end
    forced = travel_to(Time.zone.parse("2026-10-09 15:05")) { Rounds::Open.call_with_outcome(season: season, force: true).round }
    newbie = Character.find_by!(name: "Newbie")
    expect(newbie.immune_in?(forced)).to be true
    expect(forced.danger_at).to eq Time.zone.parse("2026-10-15 12:00")
    expect(forced.elimination_at).to eq Time.zone.parse("2026-10-18 20:00")

    travel_to(Time.zone.parse("2026-10-10 10:00")) { create(:character, :incoming, name: "Late") }   # odobrena posle otvaranja
    travel_to(Time.zone.parse("2026-10-11 20:00")) { RoundEliminationJob.new.perform }   # nedelja: nije njena
    expect(forced.reload).to be_open
    travel_to(Time.zone.parse("2026-10-12 00:00")) { RoundOpenJob.new.perform }          # ponedeljak: ne zatvara je...
    expect(forced.reload).to be_open
    expect(season.rounds.count).to eq 2
    late = Character.find_by!(name: "Late")                                              # ...ali novajlije ulaze u nju
    expect(late).to be_active
    expect(late.immune_in?(forced)).to be true
    travel_to(Time.zone.parse("2026-10-15 12:00")) { RoundDangerJob.new.perform }
    expect(forced.reload).to be_danger
    expect(newbie.reload).to be_active   # imuna u ovoj rundi — nije u bottom 3
    travel_to(Time.zone.parse("2026-10-18 20:00")) { RoundEliminationJob.new.perform }
    expect(forced.reload).to be_closed
    expect(Character.in_show.pluck(:name)).to match_array %w[Newbie Late]   # imune ostaju; One i Two (u opasnosti) ispadaju
  end

  # A18 — bottom 3 bez imunih
  it "Danger označava tri najslabije po glasovima, imune preskače" do
    round = create(:round, season: season)
    chars = 5.times.map { |i| create(:character, name: "C#{i}") }
    immune = create(:character, name: "New", immune_round_id: round.id)
    create(:vote, user: create(:user), character: chars[0], round: round)
    create(:vote, user: create(:user), character: chars[0], round: round)
    create(:vote, user: create(:user), character: chars[1], round: round)
    bottom = Rounds::Danger.call(round)
    expect(bottom.map(&:name)).to match_array %w[C2 C3 C4]
    expect(round.reload).to be_danger
    expect(immune.reload).to be_active
    expect(chars[0].reload).to be_active
    expect(Rounds::Danger.call(round)).to be_nil   # idempotentno
  end

  # A19 — eliminacija: najslabije ispadaju, rezultati, chatovi read_only/alumni, runda zatvorena
  it "Eliminate izbacuje najslabije, zatvara chatove (alumni za Plus sa afinitetom) i piše rezultate" do
    round = create(:round, season: season, eliminations_count: 2)
    strong = create(:character, name: "Strong")
    weak1 = create(:character, name: "Weak1", status: :danger)
    weak2 = create(:character, name: "Weak2", status: :danger)
    immune = create(:character, name: "Immune", immune_round_id: round.id)
    create(:vote, user: create(:user), character: strong, round: round)

    free_user = create(:user)
    plus_user = create(:user, :plus)
    free_match = create(:match, user: free_user, character: weak1, affinity: 90)
    plus_low = create(:match, user: plus_user, character: weak2, affinity: 10)
    plus_high = create(:match, user: create(:user, :plus), character: weak1, affinity: 60)
    waiting_plus = create(:match, user: create(:user, :plus), character: weak2, affinity: 60, status: :waiting)

    eliminated = Rounds::Eliminate.call(round)
    expect(eliminated.map(&:name)).to match_array %w[Weak1 Weak2]
    expect(weak1.reload).to be_eliminated
    expect(weak1.eliminated_round_id).to eq round.id
    expect(strong.reload).to be_active
    expect(immune.reload).to be_active
    expect(round.reload).to be_closed
    expect(round.round_results.find_by(character: strong)).to be_survived
    expect(round.round_results.find_by(character: immune)).to be_immune
    expect(round.round_results.find_by(character: weak1)).to be_eliminated

    expect(free_match.reload).to be_read_only
    expect(plus_low.reload).to be_read_only
    expect(plus_high.reload).to be_alumni
    expect(waiting_plus.reload).to be_read_only   # nikad nisu pisali — nema alumni chata (nalaz 07.10.2026)
    expect(plus_high.conversation.messages.last.body).to include("keep talking")
    expect(free_match.conversation.messages.last.body).to include("read-only")
    expect(plus_high.conversation.messages.last.body).not_to include("number")   # lik nikad ne daje kontakt
    expect(Rounds::Eliminate.call(round)).to eq []   # zatvorena runda se ne eliminiše dvaput
    expect(MetricEvent.find_by(kind: "elimination")&.count).to eq 2
  end

  it "alumni chat ostaje otvoren za pisanje, read_only ne" do
    round = create(:round, season: season, eliminations_count: 1)
    gone = create(:character, name: "Gone")
    create(:character, name: "Stays")
    create(:vote, user: create(:user), character: Character.find_by(name: "Stays"), round: round)
    plus_user = create(:user, :plus)
    alumni = create(:match, user: plus_user, character: gone, affinity: 70)
    Rounds::Eliminate.call(round)
    expect(alumni.reload).to be_alumni
    result = Chat::SendMessage.call(user: plus_user, conversation: alumni.conversation, body: "miss you already")
    expect(result.ok?).to be true
    CharacterReplyJob.drain
    expect(alumni.conversation.messages.from_character.count).to eq 1
    expect(Ai::PromptBuilder.new(alumni.conversation).system_prompt).to include("keep talking to this person")
  end

  # A39 — eliminacija SAMO iz objavljenog bottom 3: glasanje posle četvrtka ne može da izbaci nekog van opasnosti
  it "Eliminate posle objave bira samo među likovima u opasnosti" do
    round = create(:round, season: season, status: :danger, eliminations_count: 1)
    safe_low = create(:character, name: "SafeLow")                 # malo glasova, ali NIJE bila u bottom 3
    danger_high = create(:character, name: "DangerHigh", status: :danger)
    create(:vote, user: create(:user), character: danger_high, round: round)
    eliminated = Rounds::Eliminate.call(round)
    expect(eliminated.map(&:name)).to eq %w[DangerHigh]
    expect(safe_low.reload).to be_active
  end
end
