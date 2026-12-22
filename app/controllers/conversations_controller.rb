class ConversationsController < ApplicationController
  HISTORY_ON_SCREEN = 300

  before_action :require_login
  before_action :set_conversation

  def show
    @match = @conversation.match
    @character = @conversation.character
    @messages = @conversation.messages.last(HISTORY_ON_SCREEN)   # bez paginacije za sada: poslednjih N (ROADMAP 2.x)
    @remaining = Usage::Meter.remaining(current_user)
    @chat_open = @match.chat_open? && current_user.can_chat? && (@character.chattable? || @match.alumni?)
  end

  # Korisnik zatvara chat: match -> ended, mesto se oslobađa (Match after_commit -> Matches::Promote)
  def destroy
    @conversation.match.close_by_user!
    redirect_to matches_path, notice: t("chat.closed", name: @conversation.character.name)
  end

  private

  # Treće lice dobija 404, ne 403 — ne otkrivamo da chat postoji (pravilo #8)
  def set_conversation
    @conversation = Conversation.for_user(current_user).includes(match: :character).find_by!(token: params[:token])
  end
end
