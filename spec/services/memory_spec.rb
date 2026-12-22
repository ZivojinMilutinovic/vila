require "rails_helper"

RSpec.describe "Pamćenje (Memories::Summarize)" do
  let(:user) { create(:user, :plus) }
  let(:match) { create(:match, user: user) }
  let(:conversation) { match.conversation }

  # A31 — sažetak na svakih 20 poruka SAMO za plan sa pamćenjem; PromptBuilder ga ubacuje
  it "pravi sažetak posle 20 poruka i daje ga modelu u sledećem promptu" do
    19.times { |i| conversation.messages.create!(role: i.even? ? :user : :character, kind: :chat, body: "line #{i} about my dog Rex") }
    expect(Memories::Summarize.due?(conversation)).to be false
    conversation.messages.create!(role: :user, kind: :chat, body: "line 20")
    expect(Memories::Summarize.due?(conversation)).to be true

    fake = Ai::Providers::Fake.new(replies: [ "Sam has a dog named Rex and likes dry humor." ])
    memory = Memories::Summarize.new(conversation, provider: fake).call
    expect(memory.summary).to include("Rex")
    expect(memory.upto_message_id).to eq conversation.messages.last.id
    expect(fake.calls.first[:messages].first[:content]).to start_with(Memories::Summarize::PROMPT_PREFIX)
    expect(UsageDay.for(user).cost_cents).to be > 0   # i sažetak košta — beleži se

    prompt = Ai::PromptBuilder.new(conversation).messages
    expect(prompt.second[:content]).to include("Rex")
    expect(prompt.size).to eq 2 + Ai::PromptBuilder::HISTORY
  end

  it "besplatan plan nema pamćenje: nema sažetka ni u promptu" do
    free = create(:user)
    free_match = create(:match, user: free)
    20.times { |i| free_match.conversation.messages.create!(role: :user, kind: :chat, body: "msg #{i}") }
    expect(Memories::Summarize.due?(free_match.conversation)).to be false
    free_match.conversation.create_memory!(summary: "should not be used")
    prompt = Ai::PromptBuilder.new(free_match.conversation).messages
    expect(prompt.map { |m| m[:content] }.join).not_to include("should not be used")
  end

  it "CharacterReplyJob zakazuje sažetak kad se nakupi 20 poruka od poslednjeg" do
    19.times { |i| conversation.messages.create!(role: i.even? ? :user : :character, kind: :chat, body: "m#{i}") }
    Chat::SendMessage.call(user: user, conversation: conversation, body: "twenty")
    CharacterReplyJob.drain
    expect(MemorySummarizeJob.jobs.size).to eq 1
    MemorySummarizeJob.drain
    expect(conversation.reload.memory.upto_message_id).to eq conversation.messages.last.id

    Chat::SendMessage.call(user: user, conversation: conversation, body: "more")
    CharacterReplyJob.drain
    expect(MemorySummarizeJob.jobs.size).to eq 0   # tek posle novih 20
  end
end
