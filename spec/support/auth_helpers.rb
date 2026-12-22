module AuthHelpers
  # Prijava u request specovima — kroz pravu formu (/login), kao korisnik
  def login_as(user, password: "password123")
    raise "login_as: nalog ##{user.id} nema lozinku" if user.password_digest.blank?

    post "/login", params: { email: user.email, password: password }
  end
end
