module Swipes
  # Beleži swipe; na like odlučuje match (Matching::Decide), pravi Match + Conversation i naručuje prvu poruku lika.
  # Match preko limita aktivnih chatova plana ostaje `waiting` (najprirodniji upsell: „matchovala te — otvori Plus
  # ili zatvori neki chat").
  class Record
    Result = Struct.new(:swipe, :match, :conversation, :locked, keyword_init: true) do
      def matched? = match.present?
      def locked? = locked
    end

    SECOND_CHANCE_AFTER = 1.day

    def self.call(user:, character:, direction:, rng: Random)
      new(user: user, character: character, direction: direction, rng: rng).call
    end

    def initialize(user:, character:, direction:, rng:)
      @user = user
      @character = character
      @direction = direction.to_s
      @rng = rng
    end

    def call
      raise ArgumentError, "direction" unless Swipe.directions.key?(@direction)

      # Dupli tap / Back pa klik: vraća se postojeće stanje SA chatom (nil chat je davao 500 u kontroleru, nalaz 07.10.2026)
      existing = Swipe.find_by(user: @user, character: @character)
      return existing_result(existing) if existing && !second_chance?(existing)

      # Top likovi (fan favourites) daju match samo planu sa top_tier_access — like se beleži, ali bez odluke
      locked = @direction == "like" && @character.top? && !@user.plan.top_tier_access
      # guaranteed? gleda broj like-ova PRE ovog swipe-a — zato odluka pre upisa
      decide = Matching::Decide.new(@user, @character, rng: @rng)
      matched = @direction == "like" && !locked && @character.chattable? && decide.match?

      swipe = nil
      match = nil
      Swipe.transaction do
        swipe = Swipe.create!(user: @user, character: @character, direction: @direction, matched: matched)
        if matched
          status = Usage::Meter.chat_slot_available?(@user) ? :active : :waiting
          match = Match.create!(user: @user, character: @character, status: status, affinity: decide.initial_affinity)
          match.ensure_conversation!
        end
      end

      Analytics::Track.swipe(direction: @direction, result: matched ? "match" : "no_match")
      if match
        Analytics::Track.match(plan: @user.plan.key)
        CharacterOpenerJob.perform_async(match.conversation.id) if match.active?
      end
      Result.new(swipe: swipe, match: match, conversation: match&.conversation, locked: locked)
    rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
      # Istovremeni dupli POST: drugi zahtev dobija ono što je prvi napravio
      existing_result(Swipe.find_by!(user: @user, character: @character))
    end

    private

    def existing_result(swipe)
      match = Match.find_by(user: @user, character: @character)
      Result.new(swipe: swipe, match: match, conversation: match&.conversation)
    end

    # Druga šansa (Plus): like koji nije prošao sme ponovo posle SECOND_CHANCE_AFTER (odmah za top lik koji je bio
    # zaključan bez Plus-a). Stari swipe se briše i odluka se donosi iznova.
    def second_chance?(swipe)
      return false unless @direction == "like" && swipe.like? && !swipe.matched? && @user.plan.second_chance
      return false unless @character.top? || swipe.created_at < SECOND_CHANCE_AFTER.ago

      swipe.destroy!
      true
    end
  end
end
