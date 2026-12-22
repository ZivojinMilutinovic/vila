# Registracija emailom. 18+ kapija i prihvatanje Uslova su JEDNA rečenica sa checkbox-om — bez nje nalog ne nastaje.
# IP se BELEŽI (signal za admina: „N naloga sa iste adrese"), ali NE blokira automatski (CGNAT) — limit po IP je u Rack::Attack.
class RegistrationsController < ApplicationController
  def new
    redirect_to after_login_path(current_user) and return if logged_in?

    @return_to = safe_return_path(params[:return_to])
  end

  def create
    email = params[:email].to_s.strip.downcase
    password = params[:password].to_s
    return_to = safe_return_path(params[:return_to])

    unless email.match?(URI::MailTo::EMAIL_REGEXP) && password.length >= 8
      return redirect_to signup_path(return_to: return_to), alert: t("auth.email_or_password_invalid")
    end
    return redirect_to signup_path(return_to: return_to), alert: t("auth.age_required") unless params[:adult] == "1"
    return redirect_to login_path(return_to: return_to), alert: t("auth.account_exists") if User.exists?(email: email)

    user = User.new(email: email, password: password, source: "organic", signup_ip: request.remote_ip)
    user.accept_terms
    user.age_confirmed_at = Time.current
    if user.save
      Analytics::Track.signup("organic")
      finish_login(user, notice: t("auth.welcome"), return_to: return_to)
    else
      redirect_to signup_path(return_to: return_to), alert: user.errors.full_messages.first
    end
  end
end
