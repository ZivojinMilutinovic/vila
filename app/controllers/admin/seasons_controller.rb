module Admin
  class SeasonsController < BaseController
    def index
      @seasons = Season.order(number: :desc).includes(:rounds)
      @season = Season.new(number: (Season.maximum(:number) || 0) + 1, name: "Season #{(Season.maximum(:number) || 0) + 1}")
    end

    def create
      season = Season.new(params.require(:season).permit(:number, :name, :language))
      if season.save
        audit!("season.create", target: season)
        redirect_to admin_seasons_path, notice: "Season created (draft)."
      else
        redirect_to admin_seasons_path, alert: season.errors.full_messages.first
      end
    end

    def activate
      season = Season.find(params[:id])
      season.activate!
      audit!("season.activate", target: season)
      redirect_to admin_seasons_path, notice: "#{season.name} is live."
    end
  end
end
