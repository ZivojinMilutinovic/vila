module Ai
  # Jedan odgovor lika: prompt → provajder → poruka sa tokenima i cenom → dnevni zbir korisnika.
  # Pozivaju ga CharacterReplyJob (odgovor) i CharacterOpenerJob (prva poruka posle match-a).
  class Reply
    MAX_TOKENS = 180
    TEMPERATURE = 0.9
    MAX_BODY = 600

    def initialize(conversation, provider: Ai.provider, kind: :chat)
      @conversation = conversation
      @provider = provider
      @kind = kind
    end

    def call
      user = @conversation.user
      character = @conversation.character
      model = Models.for(character, user)
      # Na koju korisničku poruku se odgovara: poslednja u trenutku sastavljanja prompta (CharacterReplyJob po tome
      # zna da li je poruka poslata usred generisanja ostala bez odgovora)
      answered_id = @conversation.messages.from_user.maximum(:id)
      prompt = PromptBuilder.new(@conversation).messages
      prompt << { role: "user", content: opener_instruction } if @kind == :opener

      started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      completion = @provider.chat(messages: prompt, model: model, max_tokens: MAX_TOKENS, temperature: TEMPERATURE)
      latency_ms = ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - started) * 1000).round

      cost = Pricing.cost_cents(model, completion.prompt_tokens, completion.completion_tokens, returned_model: completion.model)
      message = nil
      Conversation.transaction do
        message = @conversation.messages.create!(
          role: :character, kind: @kind, body: clean(completion.content),
          provider: @provider.name, model: completion.model, replies_to_id: (@kind == :opener ? nil : answered_id),
          prompt_tokens: completion.prompt_tokens, completion_tokens: completion.completion_tokens,
          cost_cents: cost, latency_ms: latency_ms
        )
        @conversation.match.update_columns(last_message_at: message.created_at,
                                           messages_count: @conversation.match.messages_count + 1,
                                           updated_at: Time.current)
        UsageDay.bump!(user, prompt_tokens: completion.prompt_tokens, completion_tokens: completion.completion_tokens,
                             cost_cents: cost)
      end
      Analytics::Track.message(plan: user.plan.key, role: "character")
      message
    end

    private

    def opener_instruction
      "(You just matched. Send your first message: one or two short lines, playful, specific to who you are. No greeting like 'Hello there'.)"
    end

    # Modeli vole da dodaju navodnike, ime lika kao prefiks ili prazne redove — skidamo, i sečemo predugačko
    def clean(text)
      text = text.to_s.strip
      text = text.delete_prefix("\"").delete_suffix("\"") if text.start_with?("\"") && text.end_with?("\"")
      text = text.sub(/\A#{Regexp.escape(@conversation.character.name)}:\s*/i, "")
      text = text.gsub(/\n{3,}/, "\n\n")
      text.truncate(MAX_BODY, separator: " ")
    end
  end
end
