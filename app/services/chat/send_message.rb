module Chat
  # Jedino mesto kroz koje korisnička poruka ulazi u chat. Redom: sadržaj → nalog → chat otvoren → lik dostupan →
  # globalni budžet → dnevni limit plana → bezbednost (kriza / maloletnost: bez modela) → upis → odgovor u pozadini.
  # Svako „ne" je kratak kod greške koji kontroler prevodi u tekst (config/locales/en.yml, chat.errors.*).
  class SendMessage
    Result = Struct.new(:ok, :message, :error, :reply_enqueued, keyword_init: true) do
      def ok? = ok
    end

    MIN_DELAY = 2
    MAX_DELAY = 7

    def self.call(user:, conversation:, body:, rng: Random)
      new(user: user, conversation: conversation, body: body, rng: rng).call
    end

    def initialize(user:, conversation:, body:, rng:)
      @user = user
      @conversation = conversation
      @match = conversation.match
      @character = conversation.character
      @body = body.to_s.strip
      @rng = rng
    end

    def call
      return failure(:blank) if @body.blank?
      return failure(:too_long) if @body.length > Message::MAX_LENGTH
      return failure(:restricted) if @user.restricted?
      return failure(:not_ready) unless @user.can_chat?
      return failure(:chat_closed) unless @match.chat_open?
      return failure(:character_gone) unless @character.chattable? || @match.alumni?
      return failure(:budget) if Ai::Budget.exhausted?
      return failure(:daily_limit) unless Usage::Meter.allow?(@user)

      safety = Ai::Safety.check(@body)
      message = nil
      Conversation.transaction do
        message = @conversation.messages.create!(role: :user, kind: :chat, body: @body, flagged: !safety.clean?)
        @match.update_columns(last_message_at: message.created_at, messages_count: @match.messages_count + 1,
                              updated_at: Time.current)
        @match.bump_affinity!(1)
        UsageDay.bump!(@user, messages: 1)
      end
      Analytics::Track.message(plan: @user.plan.key, role: "user")

      return handle_crisis(message) if safety.crisis?
      return handle_minor(message) if safety.minor?

      CharacterReplyJob.perform_in(delay_seconds, @conversation.id, message.id)
      Result.new(ok: true, message: message, reply_enqueued: true)
    end

    private

    # Lik „kuca" 2–7 s: deluje stvarno i ujedno razmakne pozive modelu
    def delay_seconds
      MIN_DELAY + @rng.rand(MAX_DELAY - MIN_DELAY + 1)
    end

    # Lik izlazi iz uloge: resursi odmah, model se NE zove, čovek dobija događaj na pregled
    def handle_crisis(message)
      reply = @conversation.messages.create!(role: :character, kind: :safety, body: Ai::Safety::CRISIS_REPLY, provider: "safety")
      @conversation.update_columns(safety_flagged_at: Time.current, updated_at: Time.current)
      SafetyEvent.create!(user: @user, conversation: @conversation, message_id: message.id, kind: :crisis)
      Chat::Broadcast.message(reply)
      Result.new(ok: true, message: message, reply_enqueued: false)
    end

    # Izjava o maloletnosti: chat staje za ceo nalog, čovek pregleda (lažno pozitivan -> admin `unrestrict`)
    def handle_minor(message)
      notice = @conversation.messages.create!(role: :system, kind: :notice, body: Ai::Safety::MINOR_REPLY, provider: "safety")
      SafetyEvent.create!(user: @user, conversation: @conversation, message_id: message.id, kind: :minor)
      @user.restrict!(reason: "minor_disclosure")
      Chat::Broadcast.message(notice)
      Result.new(ok: true, message: message, reply_enqueued: false)
    end

    def failure(code)
      Result.new(ok: false, error: code, reply_enqueued: false)
    end
  end
end
