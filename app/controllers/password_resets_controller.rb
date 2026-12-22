class PasswordResetsController < ApplicationController
  def new; end

  # Uvek ista poruka (bez enumeracije naloga); mejl ide samo nalogu sa lozinkom
  def create
    email = params[:email].to_s.strip.downcase
    user = User.find_by(email: email) if email.present?
    if user && user.password_digest.present? && !user.banned?
      url = reset_password_url(user.generate_token_for(:password_reset))
      UserMailer.password_reset(user, url).deliver_later
      flash[:dev_link] = url unless Rails.env.production?
    end
    redirect_to login_path, notice: t("auth.reset_sent")
  end

  def edit
    @user = User.find_by_token_for(:password_reset, params[:token])
    redirect_to forgot_password_path, alert: t("auth.reset_invalid") unless @user
  end

  def update
    user = User.find_by_token_for(:password_reset, params[:token])
    return redirect_to forgot_password_path, alert: t("auth.reset_invalid") unless user

    password = params[:password].to_s
    return redirect_to reset_password_path(params[:token]), alert: t("auth.password_too_short") if password.length < 8

    user.update!(password: password)
    finish_login(user, notice: t("auth.password_changed"))
  end
end
