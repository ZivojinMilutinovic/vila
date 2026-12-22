module Retention
  # Rokovi čuvanja iz Politike privatnosti, sprovedeni u kodu (RetentionPurgeJob, svaki dan). Promena roka u
  # Politici = promena ovde, i obrnuto.
  class Purger
    SWIPES_WITHOUT_MATCH = 12.months     # swipe bez match-a nije potreban posle godinu dana
    CLOSED_CHATS = 24.months             # zatvoreni (read_only/ended) chatovi: poruke 24 meseca od poslednje
    REVIEWED_SAFETY_EVENTS = 3.years
    AUDIT_LOGS = 3.years

    def self.call(now: Time.current)
      swipes = Swipe.where(matched: false).where("created_at < ?", now - SWIPES_WITHOUT_MATCH).delete_all
      closed = Match.where(status: %i[read_only ended]).where("last_message_at < ?", now - CLOSED_CHATS)
      conversations = Conversation.where(match_id: closed.select(:id))
      messages = Message.where(conversation_id: conversations.select(:id)).delete_all
      Memory.where(conversation_id: conversations.select(:id)).delete_all
      safety = SafetyEvent.where.not(reviewed_at: nil).where("created_at < ?", now - REVIEWED_SAFETY_EVENTS).delete_all
      audits = AuditLog.where("created_at < ?", now - AUDIT_LOGS).delete_all
      { swipes: swipes, messages: messages, safety_events: safety, audit_logs: audits }
    end
  end
end
