module Matches
  # `waiting` match (preko limita chatova plana) postaje aktivan čim se oslobodi mesto: korisnik zatvorio chat,
  # lik eliminisana/povučena, ili je dobio Plus. Najstariji prvo. Lik koja u međuvremenu više nije u vili ide u read_only.
  # Do 07.10.2026 ovaj prelaz nije postojao — free korisnik je posle trećeg matcha zauvek gubio sve sledeće.
  class Promote
    def self.call(user)
      promoted = []
      user.matches.waiting.order(:created_at, :id).includes(:character, :conversation).each do |match|
        unless match.character.chattable?
          match.update!(status: :read_only, ended_reason: "eliminated")
          next
        end
        break unless Usage::Meter.chat_slot_available?(user)

        match.update!(status: :active)
        conversation = match.ensure_conversation!
        CharacterOpenerJob.perform_async(conversation.id) unless conversation.messages.from_character.exists?
        promoted << match
      end
      promoted
    end
  end
end
