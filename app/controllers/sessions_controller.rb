class SessionsController < ApplicationController
  # `return_to` = strana na koju se korisnik vraća posle prijave (SessionLogin#safe_return_path)
  def new
    redirect_to after_login_path(current_user) and return if logged_in?

    @return_to = safe_return_path(params[:return_to])
  end

  def create
    email = params[:email].to_s.strip.downcase
    password = params[:password].to_s
    return_to = safe_return_path(params[:return_to])

    user = User.find_by(email: email) if email.present?
    # Ista poruka za nepostojeći nalog i pogrešnu lozinku — prijava ne sme da otkrije da li adresa ima nalog
    if user.nil? || user.password_digest.blank? || !user.authenticate(password)
      redirect_to login_path(return_to: return_to), alert: t("auth.login_failed")
    elsif !user.can_login?
      redirect_to login_path(return_to: return_to), alert: t("auth.banned")
    else
      finish_login(user, return_to: return_to)
    end
  end

  def destroy
    reset_session
    redirect_to root_path, notice: t("auth.logged_out")
  end
end
