class MessagesController < ApplicationController
  before_action :require_login

  def create
    conversation = Conversation.for_user(current_user).find_by!(token: params[:token])
    result = Chat::SendMessage.call(user: current_user, conversation: conversation, body: params[:body])

    respond_to do |format|
      if result.ok?
        format.turbo_stream do
          streams = [ turbo_stream.append("messages", partial: "messages/message", locals: { message: result.message }) ]
          # Odgovor bez modela (kriza, maloletnost) je već upisan: ide i u odgovor, da redosled na ekranu bude siguran
          # (broadcast iz Chat::Broadcast može da stigne pre ovog odgovora; Turbo isti id ne dodaje dvaput)
          followup = conversation.messages.where("id > ?", result.message.id).last
          streams << turbo_stream.append("messages", partial: "messages/message", locals: { message: followup }) if followup
          streams << turbo_stream.replace("typing", partial: "conversations/typing",
                                                    locals: { active: result.reply_enqueued, name: conversation.character.name })
          # Polje za pisanje se NE zamenjuje (tastatura na telefonu bi se zatvarala) — samo greška i brojač
          streams << turbo_stream.replace("composer-error", partial: "conversations/composer_error", locals: { error: nil })
          streams << turbo_stream.replace("composer-meter", partial: "conversations/composer_meter",
                                                            locals: { conversation: conversation, remaining: Usage::Meter.remaining(current_user) })
          render turbo_stream: streams
        end
        format.html { redirect_to conversation_path(conversation) }
      else
        error = t("chat.errors.#{result.error}", limit: Usage::Meter.limit(current_user), max: Message::MAX_LENGTH)
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace("composer-error", partial: "conversations/composer_error", locals: { error: error }),
                 status: :unprocessable_entity
        end
        format.html { redirect_to conversation_path(conversation), alert: error }
      end
    end
  end
end
