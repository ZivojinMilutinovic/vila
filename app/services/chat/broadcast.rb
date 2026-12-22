module Chat
  # Turbo Stream broadcast u otvoren chat: nova poruka se DODAJE u #messages, indikator „kuca…" se gasi.
  # Stream ime = conversation (potpisano u view-u kroz `turbo_stream_from`), pa treće lice ne može da se pretplati.
  module Broadcast
    def self.message(message)
      conversation = message.conversation
      Turbo::StreamsChannel.broadcast_append_to(conversation, target: "messages", partial: "messages/message",
                                                                locals: { message: message })
      typing(conversation, false)
    rescue StandardError => e
      # Broadcast nikad ne sme da obori upis poruke — polling (poll_controller) je rezerva
      Rails.error.report(e, handled: true, context: { conversation_id: conversation&.id })
    end

    def self.typing(conversation, active)
      Turbo::StreamsChannel.broadcast_replace_to(conversation, target: "typing", partial: "conversations/typing",
                                                                 locals: { active: active, name: conversation.character.name })
    end
  end
end
