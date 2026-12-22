class AccountsController < ApplicationController
  before_action :require_login

  def show
    @plan = current_user.plan
    @sent_today = Usage::Meter.sent_today(current_user)
    @subscription = current_user.active_subscription
  end

  def update
    if current_user.update(nickname: params[:nickname])
      redirect_to account_path, notice: t("account.saved")
    else
      redirect_to account_path, alert: current_user.errors.full_messages.first
    end
  end

  # GDPR: brisanje naloga = brisanje svega (Accounts::Deleter)
  def destroy
    return redirect_to account_path, alert: t("account.confirm_delete") unless params[:confirm] == "DELETE"
    return redirect_to account_path, alert: t("account.admin_cannot_delete") if current_user.admin?

    Accounts::Deleter.call(current_user)
    reset_session
    redirect_to root_path, notice: t("account.deleted")
  end
end
