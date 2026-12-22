require "net/http"
require "json"

module Ai
  module Providers
    # OpenAI-kompatibilan /chat/completions: OpenRouter (podrazumevano), OpenAI, Groq, DeepSeek, Together...
    # Jedan adapter pokriva sve, model se bira po liku (Ai::Models). Tajne SAMO iz ENV-a.
    class OpenaiCompatible < Base
      OPEN_TIMEOUT = 5
      READ_TIMEOUT = 40

      def initialize(api_key: ENV["AI_API_KEY"], base: ENV["AI_API_BASE"].presence || "https://openrouter.ai/api/v1")
        @api_key = api_key
        @base = base.to_s.chomp("/")
      end

      def chat(messages:, model:, max_tokens: 200, temperature: 0.9)
        uri = URI("#{@base}/chat/completions")
        request = Net::HTTP::Post.new(uri)
        request["Authorization"] = "Bearer #{@api_key}"
        request["Content-Type"] = "application/json"
        request["HTTP-Referer"] = ENV["APP_HOST"].present? ? "https://#{ENV['APP_HOST']}" : "http://localhost:3000"
        request["X-Title"] = "vila"
        request.body = { model: model, messages: messages, max_tokens: max_tokens, temperature: temperature }.to_json

        response = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https",
                                   open_timeout: OPEN_TIMEOUT, read_timeout: READ_TIMEOUT) { |http| http.request(request) }
        raise ProviderError, "#{response.code}: #{response.body.to_s.truncate(300)}" unless response.is_a?(Net::HTTPSuccess)

        data = JSON.parse(response.body)
        content = data.dig("choices", 0, "message", "content").to_s
        raise ProviderError, "empty completion" if content.blank?

        usage = data["usage"] || {}
        Completion.new(content: content, model: data["model"].presence || model,
                       prompt_tokens: usage["prompt_tokens"].to_i, completion_tokens: usage["completion_tokens"].to_i)
      rescue JSON::ParserError, SocketError, Timeout::Error, Errno::ECONNREFUSED, OpenSSL::SSL::SSLError => e
        raise ProviderError, "#{e.class}: #{e.message}"
      end
    end
  end
end
