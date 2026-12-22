module Memories
  # Pamćenje za pretplatnike: na svakih EVERY poruka model sažme razgovor (ko je ko, šta su rekli, šta se dogodilo),
  # a PromptBuilder ubacuje sažetak umesto cele istorije. Jedan poziv na 20 poruka je jeftin, ceo razgovor u
  # promptu nije.
  class Summarize
    EVERY = 20
    MAX_TOKENS = 250
    PROMPT_PREFIX = "Summarize this chat".freeze

    def initialize(conversation, provider: Ai.provider)
      @conversation = conversation
      @provider = provider
    end

    # Na redu je kad se od poslednjeg sažetka nakupi EVERY poruka priče (ne „deljivo sa 20": odgovor lika uvek
    # sleće na neparan broj, pa takav uslov nikad ne bi bio ispunjen)
    def self.due?(conversation)
      return false unless conversation.user.plan.memory

      since = conversation.memory&.upto_message_id
      scope = conversation.messages.story
      scope = scope.where("id > ?", since) if since
      scope.count >= EVERY
    end

    def call
      messages = @conversation.messages.story.to_a
      return if messages.empty?

      previous = @conversation.memory&.summary.presence
      prompt = [ { role: "system", content: instruction(previous) } ]
      messages.last(EVERY * 2).each do |m|
        prompt << { role: m.character? ? "assistant" : "user", content: m.body }
      end
      prompt << { role: "user", content: "Write the summary now." }

      completion = @provider.chat(messages: prompt, model: Ai::Models.standard, max_tokens: MAX_TOKENS, temperature: 0.3)
      cost = Ai::Pricing.cost_cents(completion.model, completion.prompt_tokens, completion.completion_tokens)
      UsageDay.bump!(@conversation.user, prompt_tokens: completion.prompt_tokens,
                                          completion_tokens: completion.completion_tokens, cost_cents: cost)

      memory = @conversation.memory || @conversation.build_memory
      memory.update!(summary: completion.content.to_s.strip.truncate(3000), upto_message_id: messages.last.id)
      memory
    end

    private

    def instruction(previous)
      user_label = @conversation.user.chat_name || "the viewer"
      base = "#{PROMPT_PREFIX} between #{@conversation.character.name} (assistant) and #{user_label} (user) " \
             "in under 120 words, in third person: facts the user shared about themselves, inside jokes, what they agreed on, " \
             "and how the relationship feels. Plain text, no headings."
      previous ? "#{base}\n\nEarlier summary to merge in: #{previous}" : base
    end
  end
end
