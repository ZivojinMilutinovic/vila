module Admin
  # Uvid u tuđ chat SAMO sa razlogom (audit `conversation.read` traži reason) — GDPR higijena
  class ConversationsController < BaseController
    def show
      @conversation = Conversation.includes(match: %i[user character]).find_by!(token: params[:id])
      reason = params[:reason].to_s.strip
      if reason.blank?
        render :reason, status: :ok
      else
        audit!("conversation.read", target: @conversation, reason: reason)
        @messages = @conversation.messages.to_a
        render :show
      end
    end
  end
end
