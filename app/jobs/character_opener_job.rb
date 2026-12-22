# Prva poruka lika odmah posle match-a (Swipes::Record, Matches::Promote). Ista cev kao odgovor (Ai::Reply, kind: opener).
# Poštuje globalni budžet: kad je probijen, prva poruka se preskače — stiže kao odgovor kad korisnik napiše prvu.
class CharacterOpenerJob
  include Sidekiq::Job
  sidekiq_options queue: :critical, retry: 2

  def perform(conversation_id)
    conversation = Conversation.find_by(id: conversation_id)
    return unless conversation&.match&.active?
    return if Ai::Budget.exhausted?

    reply = conversation.with_lock do
      next if conversation.messages.from_character.exists?   # već poslata (ponovni pokušaj / dupli job)

      Ai::Reply.new(conversation, kind: :opener).call
    end
    Chat::Broadcast.message(reply) if reply
  end
end
