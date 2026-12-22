class PagesController < ApplicationController
  def home
    @contestants = Character.in_show.approved.includes(:photos).limit(8).to_a
    @round = current_round
    @season = Season.current
  end

  def how_it_works; end
  def plus
    @plus = Plan.plus
    @free = Plan.free
  end
  def about_ai; end

  def terms
    @doc = Legal::DOCS[:terms]
    @operator = Legal::OPERATOR
  end

  def privacy
    @doc = Legal::DOCS[:privacy]
    @operator = Legal::OPERATOR
  end
end
