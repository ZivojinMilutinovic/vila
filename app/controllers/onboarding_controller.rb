# 18+ kapija (Google nalozi je nisu prošli pri prijavi) + vibe kviz. Posle ovoga korisnik može da igra.
class OnboardingController < ApplicationController
  before_action :require_login

  def show
    return redirect_to swipe_path if current_user.can_play?

    @questions = Vibe::QUESTIONS
    @answers = current_user.vibe_answers
  end

  def create
    answers = params.fetch(:answers, {}).permit(*Vibe::QUESTIONS.map { |q| q[:key] }).to_h
    unless Vibe.complete?(answers)
      return redirect_to onboarding_path, alert: t("onboarding.incomplete")
    end
    if !current_user.age_confirmed? && params[:adult] != "1"
      return redirect_to onboarding_path, alert: t("auth.age_required")
    end
    # Nadimak je ono što likovi (i model) zovu korisnika — bez njega bi išao deo email adrese, što ne sme
    nickname = params[:nickname].to_s.strip.first(User::NICKNAME_MAX).presence || current_user.nickname
    return redirect_to onboarding_path, alert: t("onboarding.nickname_required") if nickname.blank?

    current_user.confirm_age_and_terms! unless current_user.age_confirmed?
    current_user.update!(vibe: { "answers" => answers, "tags" => Vibe.tags_for(answers) },
                         onboarded_at: current_user.onboarded_at || Time.current, nickname: nickname)
    redirect_to swipe_path, notice: t("onboarding.done")
  end
end
