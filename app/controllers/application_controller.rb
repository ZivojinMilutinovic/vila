class ApplicationController < ActionController::Base
  include Pagy::Method   # pagy 43: daje #pagy
  include SessionLogin

  # Donja granica = podrška za import mape (bez njih ne radi nijedan naš JS). Kao u odvlasnika.
  allow_browser versions: { safari: 16.4, chrome: 89, firefox: 108, opera: 75, ie: false }

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  helper_method :current_user, :logged_in?, :admin_session?, :current_round, :unread_matches_count

  BOT_UA = /bot|crawl|spider|slurp|preview|facebookexternalhit|whatsapp|viber|telegram|curl|wget/i

  private

  def bot_request?
    request.user_agent.to_s.match?(BOT_UA)
  end

  # Metrike broje samo stvarne posete ljudi — bez botova i admina (QA bi kvario brojeve)
  def countable_visit?
    !bot_request? && !current_user&.admin?
  end

  # Ban važi ODMAH i za već otvorene sesije (User.for_session): iz takve sesije se brišu SAMO ključevi prijave.
  # Ne `reset_session`: current_user se prvi put zove i usred renderovanja (layout), a reset bi poništio CSRF token.
  def current_user
    return @current_user if defined?(@current_user)
    @current_user = User.for_session(session)
    if @current_user.nil? && session[:user_id]
      session.delete(:user_id)
      session.delete(:auth_fp)
    end
    @current_user
  end

  def logged_in?
    current_user.present?
  end

  def current_round
    return @current_round if defined?(@current_round)
    @current_round = Round.current
  end

  # Matchevi u kojima je POSLEDNJA poruka od lika — gruba „čeka te odgovor" oznaka za meni (bez read_at kolone)
  def unread_matches_count
    return 0 unless logged_in?
    @unread_matches_count ||= current_user.matches.chat_open.joins(:conversation)
      .where("EXISTS (SELECT 1 FROM messages m WHERE m.conversation_id = conversations.id AND m.role = :role
              AND m.id = (SELECT MAX(id) FROM messages WHERE conversation_id = conversations.id))",
             role: Message.roles[:character]).count
  end

  def require_login
    return if logged_in?

    return_to = safe_return_path(request.get? ? request.fullpath : request.referer)
    redirect_to login_path(return_to: return_to), alert: t("auth.login_required")
  end

  # Swipe, chat i glasanje: nalog mora da prođe 18+ kapiju i kviz; ograničen nalog vidi objašnjenje na nalogu
  def require_player
    require_login
    return if performed?
    return redirect_to account_path, alert: t("auth.restricted") if current_user.restricted?
    return redirect_to onboarding_path unless current_user.can_play?

    touch_activity
  end

  # „Poslednja aktivnost" se beležila samo pri prijavi; sad i pri igri, najviše jednom na sat (bez upisa na svaki klik)
  def touch_activity
    return if current_user.last_active_at && current_user.last_active_at > 1.hour.ago

    current_user.update_column(:last_active_at, Time.current)
  end

  def require_admin
    redirect_to root_path unless current_user&.admin?
  end

  # Mesto za drugu proveru (TOTP) kad se prenese iz odvlasnika (faza 2); do tada admin = uloga
  def admin_session?
    current_user&.admin? || false
  end
end
