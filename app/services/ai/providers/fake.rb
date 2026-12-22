module Ai
  module Providers
    # Deterministični provajder za dev i test: nula troška, bez mreže. Odgovor zavisi od poslednje korisničke
    # poruke i imena lika (iz system prompta), pa chat u dev-u „liči" na razgovor. Specovi mogu da zadaju
    # tačne odgovore: `Fake.new(replies: ["prvi", "drugi"])` — troše se redom, pa se vraća na podrazumevane.
    class Fake < Base
      REACTIONS = [
        "haha ok that's actually cute",
        "wait, tell me more about that",
        "hmm, bold of you",
        "you're trouble, I can tell",
        "ok I like where this is going"
      ].freeze

      def initialize(replies: [])
        @replies = replies.dup
        @calls = []
      end

      attr_reader :calls

      def chat(messages:, model:, max_tokens: 200, temperature: 0.9)
        @calls << { messages: messages, model: model }
        content = @replies.shift || default_reply(messages)
        # join, ne sum: Rubyjev Array#sum bez početne vrednosti kreće od 0 i pada na prvom stringu (TypeError —
        # oborio je 12 specova u prvom rspec prolazu, 07.10.2026)
        prompt_text = messages.map { |m| m[:content].to_s }.join
        Completion.new(content: content, model: model,
                       prompt_tokens: estimate_tokens(prompt_text),
                       completion_tokens: estimate_tokens(content))
      end

      private

      def default_reply(messages)
        system = messages.find { |m| m[:role] == "system" }&.dig(:content).to_s
        return "Summary: #{summary_of(messages)}" if system.start_with?(Memories::Summarize::PROMPT_PREFIX)

        last_user = messages.reverse.find { |m| m[:role] == "user" }&.dig(:content).to_s
        name = system[/You are (\w+)/, 1] || "me"
        reaction = REACTIONS[last_user.length % REACTIONS.length]
        echo = last_user.split(/\s+/).first(4).join(" ")
        echo.present? ? "#{reaction} — \"#{echo}\"? 😏 (#{name})" : "#{reaction} (#{name})"
      end

      def summary_of(messages)
        messages.select { |m| m[:role] == "user" }.map { |m| m[:content].to_s.truncate(60) }.last(3).join(" / ").presence || "nothing yet"
      end

      # Gruba procena: ~4 znaka po tokenu (dovoljno za računanje troška u dev-u)
      def estimate_tokens(text)
        (text.to_s.length / 4.0).ceil
      end
    end
  end
end
