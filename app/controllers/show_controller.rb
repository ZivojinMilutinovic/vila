# Tabla showa: ko je u vili, glasovi ove nedelje, bottom 3 posle četvrtka, odbrojavanje do eliminacije.
class ShowController < ApplicationController
  def index
    @season = Season.current
    @round = current_round
    @contestants = Character.in_show.approved.includes(:photos).to_a
    counts = @round ? @round.vote_counts : {}
    @contestants.sort_by! { |c| [ -counts.fetch(c.id, 0), c.name ] }
    @counts = counts
    @my_vote = Vote.today_for(current_user) if logged_in?
    @last_results = Round.closed.order(elimination_at: :desc).first&.round_results&.includes(:character)&.eliminated.to_a
  end
end
