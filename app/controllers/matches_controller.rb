class MatchesController < ApplicationController
  before_action :require_player

  def index
    @matches = current_user.matches.listed.includes(:conversation, character: :photos)
                           .order(Arel.sql("COALESCE(matches.last_message_at, matches.created_at) DESC"))
    @open_slots = Usage::Meter.chat_slot_available?(current_user)
  end
end
