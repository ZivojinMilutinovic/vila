module Admin
  class SafetyEventsController < BaseController
    def index
      @events = SafetyEvent.includes(:user, conversation: { match: :character }).order(created_at: :desc).limit(100)
    end

    def review
      event = SafetyEvent.find(params[:id])
      event.update!(reviewed_at: Time.current)
      audit!("safety_event.review", target: event)
      redirect_to admin_safety_events_path, notice: "Marked as reviewed."
    end
  end
end
