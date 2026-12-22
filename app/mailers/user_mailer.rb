class UserMailer < ApplicationMailer
  # Sve ide sa `deliver_later` (red `mailers`): pad provajdera ne sme da obori reset lozinke.
  # Provera `banned?` se izvršava u RADNIKU, u trenutku slanja.
  def password_reset(user, url)
    return if user.banned? || user.email.blank?

    @user = user
    @url = url
    mail to: user.email, subject: "Reset your password"
  end
end
