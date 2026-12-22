# Odgovor lika na korisničku poruku (Chat::SendMessage ga zakazuje sa kašnjenjem 2–7 s = „kuca…").
# retry: 2 — model koji ne odgovori posle tri pokušaja ostavlja poruku bez odgovora; korisnik piše dalje.
#
# Zaključavanje po razgovoru (with_lock): dva joba (dve brze poruke) nikad ne generišu istovremeno — nema duplih
# odgovora ni duplog plaćanja. Posle brave se proverava `replies_to_id`: ako je neki odgovor već obuhvatio ovu
# poruku (odgovorio na nju ili na kasniju), job ne radi ništa; ako je odgovor stigao PRE nego što je ova poruka
# ušla u prompt, ova poruka dobija svoj odgovor.
class CharacterReplyJob
  include Sidekiq::Job
  sidekiq_options queue: :critical, retry: 2

  def perform(conversation_id, user_message_id)
    conversation = Conversation.find_by(id: conversation_id)
    return unless conversation&.match&.chat_open?

    reply = conversation.with_lock do
      next unless Message.exists?(id: user_message_id, conversation_id: conversation_id)
      next if conversation.messages.from_character.where("replies_to_id >= ?", user_message_id).exists?

      # Obaveštenje „nije čovek" na svaka 3 sata razgovora ide PRE odgovora
      disclosure = Chat::Disclosure.renew!(conversation)
      Chat::Broadcast.message(disclosure) if disclosure
      Ai::Reply.new(conversation).call
    end
    return unless reply

    Chat::Broadcast.message(reply)
    MemorySummarizeJob.perform_async(conversation.id) if Memories::Summarize.due?(conversation)
  end
end
