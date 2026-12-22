require "rails_helper"

RSpec.describe "Modeli — osnovna pravila" do
  it "User: email jedinstven i normalizovan, lozinka 8+, sesija zavisi od otiska lozinke" do
    user = create(:user, email: " Mixed@Example.COM ")
    expect(user.email).to eq "mixed@example.com"
    expect(build(:user, email: "mixed@example.com")).not_to be_valid
    expect(build(:user, password: "short")).not_to be_valid
    session = { user_id: user.id, auth_fp: user.session_fingerprint }
    expect(User.for_session(session)).to eq user
    user.update!(password: "newpassword99")
    expect(User.for_session(session)).to be_nil
    expect(user.display_name).to eq "Sam"
    expect(create(:user, nickname: nil, email: "zed@example.com").display_name).to eq "zed"
  end

  it "Plan: podrazumevani planovi postoje i ne prepisuju izmene admina" do
    Plan.free.update!(daily_message_limit: 25)
    Plan.ensure_defaults!
    expect(Plan.free.daily_message_limit).to eq 25
    expect(Plan.plus.memory).to be true
    expect(create(:user).plan).to eq Plan.free
  end

  it "Subscription: najviše jedna važeća; istekla ne važi" do
    user = create(:user)
    first = Subscription.grant!(user: user, plan: Plan.plus, days: 30)
    second = Subscription.grant!(user: user, plan: Plan.plus, days: 10)
    expect(first.reload).to be_cancelled
    expect(user.active_subscription).to eq second
    second.update!(ends_at: 1.hour.ago)
    expect(user.active_subscription).to be_nil
    expect(user.plan).to eq Plan.free
  end

  it "Conversation: token od 24 znaka u URL-u, pristup samo vlasniku" do
    match = create(:match)
    expect(match.conversation.to_param).to eq match.conversation.token
    expect(match.conversation.token.length).to eq 24
    expect(Conversation.for_user(match.user)).to include(match.conversation)
    expect(Conversation.for_user(create(:user))).to be_empty
  end

  it "Match: afinitet raste do 100; zatvaranje posle eliminacije zavisi od plana i afiniteta" do
    match = create(:match, affinity: 99)
    match.bump_affinity!(5)
    expect(match.affinity).to eq 100
    match.close_after_elimination!
    expect(match).to be_read_only
    plus = create(:match, user: create(:user, :plus), affinity: Match::ALUMNI_AFFINITY)
    plus.close_after_elimination!
    expect(plus).to be_alumni
  end

  it "Vote: jedan dnevno po korisniku, cast! vraća nil za drugi" do
    user = create(:user)
    round = create(:round)
    expect(Vote.cast!(user: user, character: create(:character), round: round)).to be_present
    expect(Vote.cast!(user: user, character: create(:character), round: round)).to be_nil
    expect(Vote.count).to eq 1
  end

  it "Character: odobrenje profila traži bar jednu odobrenu profilnu sliku" do
    draft = create(:character, :draft)
    expect(draft.approvable?).to be false
    expect { draft.approve! }.to raise_error(ActiveRecord::RecordInvalid)
    expect(draft.reload).to be_draft
    with_photo = create(:character, :draft, :with_photo)
    expect(with_photo.approvable?).to be true
    with_photo.approve!
    expect(with_photo).to be_incoming
  end

  it "Character: javna strana samo odobrenih u showu ili eliminisanih; cover je odobrena profilna" do
    draft = create(:character, :draft)
    live = create(:character, :with_photo)
    expect(Character.with_public_page).to include(live)
    expect(Character.with_public_page).not_to include(draft)
    expect(live.cover_photo).to be_present
    live.photos.update_all(approved_at: nil)
    expect(live.reload.cover_photo).to be_nil
  end

  it "Analytics::Track: zbirovi bez identiteta, nepoznate dimenzije se odbacuju" do
    Analytics::Track.call(:swipe, direction: "like", result: "match", user_id: 5)
    Analytics::Track.call(:swipe, direction: "like", result: "match")
    event = MetricEvent.find_by(kind: "swipe")
    expect(event.count).to eq 2
    expect(event.dimensions).to eq("direction" => "like", "result" => "match")
    expect(Analytics::Track.swipe(direction: "weird", result: "match")).to be_nil
    expect(MetricEvent.of("swipe", Date.current..Date.current).sum_by(:result)).to eq({ "match" => 2 })
  end
end
