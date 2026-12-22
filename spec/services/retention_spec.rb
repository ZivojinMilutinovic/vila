require "rails_helper"

# A32 — rokovi čuvanja iz Politike privatnosti, sprovedeni u kodu
RSpec.describe Retention::Purger do
  it "briše stare swipe-ove bez match-a, poruke zatvorenih chatova, pregledane događaje i stari audit" do
    old_swipe = create(:swipe, created_at: 13.months.ago)
    fresh_swipe = create(:swipe, created_at: 2.months.ago)
    matched_swipe = create(:swipe, matched: true, created_at: 13.months.ago)

    closed = create(:match, status: :read_only, last_message_at: 25.months.ago)
    closed.conversation.messages.create!(role: :user, kind: :chat, body: "old words")
    open = create(:match, last_message_at: 25.months.ago)
    open.conversation.messages.create!(role: :user, kind: :chat, body: "still open")

    admin = create(:user, :admin)
    AuditLog.create!(admin: admin, action: "x", created_at: 4.years.ago)
    AuditLog.create!(admin: admin, action: "y", created_at: 1.year.ago)
    SafetyEvent.create!(user: admin, kind: :crisis, reviewed_at: Time.current, created_at: 4.years.ago)
    SafetyEvent.create!(user: admin, kind: :crisis, reviewed_at: nil, created_at: 4.years.ago)

    result = described_class.call
    expect(result[:swipes]).to eq 1
    expect(Swipe.exists?(old_swipe.id)).to be false
    expect(Swipe.exists?(fresh_swipe.id)).to be true
    expect(Swipe.exists?(matched_swipe.id)).to be true
    expect(Message.where(body: "old words")).to be_empty
    expect(Message.where(body: "still open")).to exist
    expect(AuditLog.where(action: "x")).to be_empty
    expect(AuditLog.where(action: "y")).to exist
    expect(SafetyEvent.count).to eq 1
    expect(SafetyEvent.first.reviewed_at).to be_nil
  end
end
