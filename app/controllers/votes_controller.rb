class VotesController < ApplicationController
  before_action :require_player

  def create
    round = current_round
    return redirect_to show_path, alert: t("vote.no_round") unless round&.live?

    character = Character.in_show.approved.find_by(id: params[:character_id])
    return redirect_to show_path, alert: t("vote.gone") unless character

    vote = Vote.cast!(user: current_user, character: character, round: round)
    if vote
      Analytics::Track.vote
      redirect_to show_path, notice: t("vote.cast", name: character.name)
    else
      redirect_to show_path, alert: t("vote.already")
    end
  end
end
