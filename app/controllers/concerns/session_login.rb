# Zajednički završetak prijave — koriste ga email prijava, registracija i Google prijava (kao u odvlasnika).
module SessionLogin
  private

  def finish_login(user, notice: t("auth.logged_in"), return_to: nil)
    start_session(user)
    user.update_columns(last_active_at: Time.current)
    redirect_to return_to || after_login_path(user), notice: notice
  end

  # Povratak posle prijave putuje kroz URL (`/login?return_to=...` -> skriveno polje forme / parametar Google
  # dugmeta), NE kroz sesiju. Prihvata se SAMO putanja na našem sajtu; "//drugi.sajt", "\\drugi.sajt" i šeme
  # (javascript:) se odbacuju (otvoreno preusmeravanje). Dužina je ograničena.
  RETURN_PATH_MAX = 500

  def safe_return_path(location)
    return if location.blank? || location.to_s.length > RETURN_PATH_MAX

    uri = URI.parse(location.to_s)
    return if uri.host.present? && uri.host != request.host

    path = uri.path.to_s
    return unless path.start_with?("/") && !path.start_with?("//") && !path.include?("\\")
    return if [ login_path, signup_path ].include?(path)

    uri.query.present? ? "#{path}?#{uri.query}" : path
  rescue URI::Error   # i InvalidComponentError („mailto:a@b@c") — ne samo InvalidURIError (nalaz 07.10.2026)
    nil
  end

  # Nova sesija posle prijave: ID naloga + otisak lozinke. Otisak se poredi na svakom zahtevu (User.for_session),
  # pa promena ili reset lozinke izbacuje SVE sesije otvorene sa starom.
  def start_session(user)
    reset_session
    session[:user_id] = user.id
    session[:auth_fp] = user.session_fingerprint
  end

  # Posle prijave: admin u panel, korisnik bez kviza na onboarding, ostali na swipe
  def after_login_path(user)
    return admin_root_path if user.admin?
    return onboarding_path unless user.can_play?

    swipe_path
  end
end
