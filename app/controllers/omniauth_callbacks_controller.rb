# Prijava Google nalogom (pojednostavljena verzija iz odvlasnika):
#   1. Google MORA da kaže da je email potvrđen — inače bi povezivanje po adresi bilo preuzimanje tuđeg naloga.
#   2. Traži se prvo po `google_uid` (stabilan `sub`), pa tek onda po emailu (povezivanje postojećeg naloga).
#   3. Nov nalog NE prolazi 18+ kapiju ovde (checkbox nije na Google dugmetu) — prolazi je na /welcome.
class OmniauthCallbacksController < ApplicationController
  def google
    auth = request.env["omniauth.auth"]
    return redirect_to login_path, alert: t("auth.google_failed") if auth.blank?

    email = auth.info&.email.to_s.strip.downcase
    uid = auth.uid.to_s
    return redirect_to login_path, alert: t("auth.google_failed") if email.blank? || uid.blank?
    return redirect_to login_path, alert: t("auth.google_email_unverified") unless google_email_verified?(auth)

    request_params = request.env["omniauth.params"] || {}
    user = User.find_by(google_uid: uid) || User.find_by(email: email)
    if user
      return redirect_to login_path, alert: t("auth.banned") unless user.can_login?

      user.google_uid ||= uid
      user.save!(validate: false)
      finish_login(user, return_to: safe_return_path(request_params["return_to"]))
    else
      user = User.new(email: email, google_uid: uid, source: "google", signup_ip: request.remote_ip,
                      nickname: auth.info&.first_name.presence&.first(User::NICKNAME_MAX))
      user.save!
      Analytics::Track.signup("google")
      finish_login(user, notice: t("auth.welcome"), return_to: safe_return_path(request_params["return_to"]))
    end
  end

  # OmniAuth request faza je POST i presreće je middleware — do ove akcije se stiže samo bez ključeva u ENV-u
  def passthru
    redirect_to login_path, alert: t("auth.google_unavailable")
  end

  def failure
    redirect_to login_path, alert: t("auth.google_failed")
  end

  private

  # Ključ stiže različito zavisno od toga da li je odgovor parsiran iz JWT-a ili sa userinfo endpointa
  def google_email_verified?(auth)
    [ auth.info&.email_verified, auth.extra&.raw_info&.email_verified ]
      .compact.any? { |v| v.to_s == "true" }
  end
end
