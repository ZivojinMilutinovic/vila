module Admin
  class UsersController < BaseController
    before_action :set_user, except: :index

    def index
      scope = User.order(created_at: :desc)
      @q = params[:q].to_s.strip
      scope = scope.where("email ILIKE :q OR nickname ILIKE :q", q: "%#{User.sanitize_sql_like(@q)}%") if @q.present?
      @pagy, @users = pagy(scope, limit: 30)
    end

    def show
      @matches = @user.matches.includes(:character, :conversation).order(created_at: :desc)
      @usage = @user.usage_days.order(day: :desc).limit(14)
      @safety_events = @user.safety_events.order(created_at: :desc)
      @subscription = @user.active_subscription
      @plans = Plan.order(:position)
    end

    # Beta: plan se dodeljuje ručno (komplimenti), dok provajder naplate ne stigne
    def grant_plan
      plan = Plan.find(params[:plan_id])
      days = params[:days].presence&.to_i
      Subscription.grant!(user: @user, plan: plan, days: days, source: "manual")
      Analytics::Track.subscription(plan: plan.key, source: "manual")
      audit!("user.grant_plan", target: @user, metadata: { plan: plan.key, days: days })
      redirect_to admin_user_path(@user), notice: "#{plan.name} granted."
    end

    def restrict
      @user.restrict!(reason: params[:reason].presence || "admin")
      audit!("user.restrict", target: @user, reason: params[:reason].presence)
      redirect_to admin_user_path(@user), notice: "Restricted."
    end

    def unrestrict
      @user.unrestrict!
      @user.safety_events.pending.minor.update_all(reviewed_at: Time.current)   # krizni ostaju na pregledu
      audit!("user.unrestrict", target: @user)
      redirect_to admin_user_path(@user), notice: "Restriction lifted."
    end

    def ban
      @user.ban!(reason: params[:reason].presence || "admin")
      audit!("user.ban", target: @user, reason: params[:reason].presence)
      redirect_to admin_user_path(@user), notice: "Banned."
    end

    def unban
      @user.unban!
      audit!("user.unban", target: @user)
      redirect_to admin_user_path(@user), notice: "Unbanned."
    end

    private

    def set_user
      @user = User.find(params[:id])
    end
  end
end
