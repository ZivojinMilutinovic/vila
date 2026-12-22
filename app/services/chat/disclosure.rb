module Chat
  # Obaveštenje da sagovornik NIJE čovek: na početku svakog chata i ponovo na svaka EVERY sata razgovora (zakoni o
  # companion aplikacijama u SAD — NY/CA — traže obaveštenje na početku i periodično; bedž „AI" u zaglavlju nije
  # dovoljan). Sistemska poruka sa provider "disclosure" — po tome se prepoznaje poslednja.
  module Disclosure
    EVERY = 3.hours
    PROVIDER = "disclosure".freeze

    def self.text(character)
      "#{character.name} is an AI character, not a real person. Nothing she says is advice, and she will never ask you for money or to meet."
    end

    def self.create!(conversation)
      conversation.messages.create!(role: :system, kind: :notice, body: text(conversation.character), provider: PROVIDER)
    end

    # Novo obaveštenje kad je od poslednjeg prošlo EVERY; vraća poruku ili nil
    def self.renew!(conversation)
      last = conversation.messages.where(provider: PROVIDER).maximum(:created_at)
      return if last && last > EVERY.ago

      create!(conversation)
    end
  end
end
