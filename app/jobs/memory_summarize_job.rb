class MemorySummarizeJob
  include Sidekiq::Job
  sidekiq_options queue: :low, retry: 1

  def perform(conversation_id)
    conversation = Conversation.find_by(id: conversation_id)
    return unless conversation && conversation.user.plan.memory
    return if Ai::Budget.exhausted?   # sažetak je poziv modelu kao i svaki drugi — plafon važi

    Memories::Summarize.new(conversation).call
  end
end
