require "rails_helper"

RSpec.describe "Ai provajderi" do
  let(:messages) { [ { role: "system", content: "You are Lena, 26." }, { role: "user", content: "hey there" } ] }

  # A26 — Fake: determinističan, beleži pozive, zadate odgovore troši redom
  it "Fake vraća isti odgovor za isti ulaz i broji tokene" do
    fake = Ai::Providers::Fake.new
    a = fake.chat(messages: messages, model: "m")
    b = fake.chat(messages: messages, model: "m")
    expect(a.content).to eq b.content
    expect(a.content).to include("Lena")
    expect(a.prompt_tokens).to be > 0
    expect(a.completion_tokens).to be > 0
    expect(fake.calls.size).to eq 2
    expect(fake.name).to eq "fake"

    scripted = Ai::Providers::Fake.new(replies: [ "one", "two" ])
    expect(scripted.chat(messages: messages, model: "m").content).to eq "one"
    expect(scripted.chat(messages: messages, model: "m").content).to eq "two"
    expect(scripted.chat(messages: messages, model: "m").content).to include("Lena")
  end

  # A27 — OpenAI-kompatibilan adapter: parsira odgovor, tokene, grešku; mreža je stubovana (webmock)
  it "OpenaiCompatible šalje chat/completions i čita usage" do
    stub_request(:post, "https://openrouter.ai/api/v1/chat/completions")
      .with(headers: { "Authorization" => "Bearer sk-test" })
      .to_return(status: 200, headers: { "Content-Type" => "application/json" },
                 body: { model: "openai/gpt-4o-mini", choices: [ { message: { content: "hey yourself 😏" } } ],
                         usage: { prompt_tokens: 120, completion_tokens: 9 } }.to_json)
    provider = Ai::Providers::OpenaiCompatible.new(api_key: "sk-test", base: "https://openrouter.ai/api/v1")
    completion = provider.chat(messages: messages, model: "openai/gpt-4o-mini", max_tokens: 50)
    expect(completion.content).to eq "hey yourself 😏"
    expect(completion.prompt_tokens).to eq 120
    expect(completion.completion_tokens).to eq 9
    expect(completion.model).to eq "openai/gpt-4o-mini"
    expect(provider.name).to eq "openai_compatible"
  end

  it "OpenaiCompatible diže ProviderError na HTTP grešku i prazan odgovor" do
    stub_request(:post, "https://api.example.com/v1/chat/completions").to_return(status: 429, body: "rate limited")
    provider = Ai::Providers::OpenaiCompatible.new(api_key: "k", base: "https://api.example.com/v1/")
    expect { provider.chat(messages: messages, model: "m") }.to raise_error(Ai::ProviderError, /429/)

    stub_request(:post, "https://api.example.com/v1/chat/completions")
      .to_return(status: 200, body: { choices: [ { message: { content: "" } } ] }.to_json)
    expect { provider.chat(messages: messages, model: "m") }.to raise_error(Ai::ProviderError, /empty/)
  end

  it "pravi HTTP poziv bez stuba pada (webmock) — nijedan spec ne troši pare" do
    provider = Ai::Providers::OpenaiCompatible.new(api_key: "k", base: "https://real.example.com/v1")
    expect { provider.chat(messages: messages, model: "m") }.to raise_error(WebMock::NetConnectNotAllowedError)
  end
end
