module Ai
  module Providers
    # Ugovor provajdera: `chat(messages:, model:, max_tokens:, temperature:) -> Ai::Completion`.
    # messages: [{ role: "system"|"user"|"assistant", content: "..." }, ...]
    class Base
      def name
        self.class.name.demodulize.underscore
      end

      def chat(messages:, model:, max_tokens: 200, temperature: 0.9)
        raise NotImplementedError
      end
    end
  end
end
