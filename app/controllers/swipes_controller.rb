class SwipesController < ApplicationController
  before_action :require_player

  def index
    @character = Character.deck_for(current_user).includes(:photos).first
    @result = flash[:swipe_result]
    @remaining_chats = Usage::Meter.chat_slot_available?(current_user)
  end

  def create
    character = Character.in_show.approved.find_by(id: params[:character_id])
    return redirect_to swipe_path, alert: t("swipe.gone") unless character

    result = Swipes::Record.call(user: current_user, character: character, direction: params[:direction])
    flash[:swipe_result] = swipe_result(result, character)
    redirect_to swipe_path
  rescue ArgumentError
    redirect_to swipe_path, alert: t("swipe.invalid")
  end

  private

  # Rezultat se prikazuje na sledećem ekranu (kartica iznad decka); nosi samo ono što view treba
  def swipe_result(result, character)
    if result.matched? && result.match.active? && result.conversation
      { "kind" => "match", "name" => character.name, "token" => result.conversation.token }
    elsif result.matched?
      { "kind" => "waiting", "name" => character.name }
    elsif result.locked?
      { "kind" => "locked", "name" => character.name }
    elsif result.swipe.like?
      { "kind" => "passed", "name" => character.name }
    else
      { "kind" => "skipped", "name" => character.name }
    end
  end
end
