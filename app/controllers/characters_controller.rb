# Javni profili likova (SEO + deljenje). Nacrti i povučeni likovi = 404.
class CharactersController < ApplicationController
  def index
    @contestants = Character.in_show.approved.includes(:photos).order(:name)
    @alumni = Character.eliminated.approved.includes(:photos).order(eliminated_at: :desc).limit(12)
  end

  def show
    @character = Character.with_public_page.includes(:photos).find(params[:id])
    @match = current_user&.matches&.find_by(character: @character)
    @swiped = current_user&.swipes&.exists?(character: @character)
    @round = current_round
    @votes = @round ? @round.votes_for(@character) : 0
  end
end
