module Admin
  # Ručno pokretanje koraka nedeljnog ciklusa (isti servisi kao cron) — za QA i za slučaj da cron zakaže.
  class RoundsController < BaseController
    def index
      @rounds = Round.includes(:season).order(starts_at: :desc).limit(30)
      @season = Season.current
      @current = Round.current
    end

    def show
      @round = Round.find(params[:id])
      @results = @round.round_results.includes(:character).order(votes_count: :desc)
      @counts = @round.vote_counts
      @contestants = Character.in_show.approved.to_a.sort_by { |c| -@counts.fetch(c.id, 0) }
    end

    def open_now
      return redirect_to admin_rounds_path, alert: "No active season." unless Season.current

      outcome = Rounds::Open.call_with_outcome(force: true)
      round = outcome.round
      audit!("round.open", target: round, metadata: { entered: outcome.entered.map(&:id) })
      redirect_to admin_rounds_path, notice: "Round #{round.number} is #{round.status} — #{outcome.entered.size} contestant(s) entered."
    end

    def danger_now
      bottom = Rounds::Danger.call
      audit!("round.danger", target: Round.current, metadata: { bottom: bottom.to_a.map(&:id) })
      redirect_to admin_rounds_path, notice: bottom ? "Bottom #{bottom.size} announced." : "No open round."
    end

    def eliminate_now
      round = Round.current
      eliminated = Rounds::Eliminate.call(round)
      audit!("round.eliminate", target: round, metadata: { eliminated: eliminated.map(&:id) })
      redirect_to admin_rounds_path, notice: round ? "Eliminated: #{eliminated.map(&:name).join(', ').presence || 'nobody'}." : "No live round."
    end
  end
end
