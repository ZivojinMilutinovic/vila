module Accounts
  # Brisanje naloga na zahtev (GDPR): sve što je vezano za korisnika — swipe-ovi, matchevi, chatovi i poruke,
  # glasovi, pretplate, dnevni zbirovi, bezbednosni događaji — nestaje sa nalogom (dependent: :destroy).
  # Ostaju samo zbirne metrike bez identiteta (metric_events) i audit admina (bez ličnih podataka u metadata).
  class Deleter
    def self.call(user)
      # Admin nalog nosi audit_logs (FK) — briše se iz konzole tek posle prenosa audita; ne iz aplikacije
      raise ArgumentError, "admin account can't be deleted from the app" if user.admin?

      user.transaction do
        Vote.where(user_id: user.id).delete_all
        user.destroy!
      end
      true
    end
  end
end
