module Admin
  class DashboardController < BaseController
    def index
      today = Date.current
      usage_today = UsageDay.where(day: today)
      @stats = {
        users_total: User.count,
        signups_today: User.where(created_at: today.all_day).count,
        active_today: usage_today.count,
        messages_today: usage_today.sum(:messages_count),
        cost_today_cents: usage_today.sum(:cost_cents).to_f,
        budget_cents: Ai::Budget.limit_cents,
        subscribers: Subscription.current.count,
        matches_today: Match.where(created_at: today.all_day).count,
        votes_today: Vote.where(voted_on: today).count,
        contestants: Character.in_show.count,
        drafts: Character.draft.count,
        pending_photos: CharacterPhoto.pending.count,
        safety_pending: SafetyEvent.pending.count
      }
      @round = Round.current
      @season = Season.current
      @provider = Ai.provider.name
      @recent_days = UsageDay.where(day: (today - 13)..today).group(:day)
                             .pluck(:day, Arel.sql("SUM(messages_count)"), Arel.sql("SUM(cost_cents)"))
                             .sort_by(&:first)
    end
  end
end
