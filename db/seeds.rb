# Idempotentno — sme da se pokrene više puta.
#
# Produkcija: bin/docker-entrypoint zove `db:prepare`, koji pri PRVOM boot-u učita šemu i pokrene ovaj fajl.
# Zato u produkciji admin MORA da dođe iz ENV-a (ADMIN_EMAIL, ADMIN_PASSWORD) — podrazumevana lozinka na javnom
# serveru bi bila poklon. Lokalno i u testu podrazumevane vrednosti ostaju radi lakoće.
Plan.ensure_defaults!

admin_email = ENV["ADMIN_EMAIL"].presence
admin_password = ENV["ADMIN_PASSWORD"].presence

if Rails.env.production?
  abort "seeds: u produkciji su OBAVEZNI ADMIN_EMAIL i ADMIN_PASSWORD (v. .env.production.example)" if admin_email.blank? || admin_password.blank?
  abort "seeds: ADMIN_PASSWORD mora imati bar 12 znakova" if admin_password.length < 12
else
  admin_email ||= "admin@vila.local"
  admin_password ||= "password123"
end

admin = User.find_or_initialize_by(email: admin_email)
# Lozinka se postavlja samo za NOV nalog ili kad je eksplicitno data kroz ENV — ponovni `db:seed` ne sme da tiho
# vrati lozinku koju je admin u međuvremenu promenio.
admin.password = admin_password if admin.new_record? || ENV["ADMIN_PASSWORD"].present?
admin.role = :admin
admin.nickname ||= "Admin"
admin.age_confirmed_at ||= Time.current
admin.onboarded_at ||= Time.current
admin.accept_terms if admin.terms_version.blank?
admin.save!
puts "Admin: #{admin.email}#{Rails.env.production? ? '' : ' / lozinka iz ADMIN_PASSWORD (podrazumevano: password123)'}"

# Lokalni show: sezona 1, 12 likova sa placeholder slikama, svi odobreni i u vili, runda otvorena — da se klikće odmah.
unless Rails.env.production?
  season = Season.current || Season.create!(number: 1, name: "Season 1", status: :active, starts_on: Date.current)

  if Character.count < 12
    Characters::Factory.generate!(12 - Character.count, rng: Random.new(2026), season: season)
    puts "Generisano likova: #{Character.count}"
  end

  # Prvo slike (odobrenje profila traži bar jednu odobrenu), pa profil
  Character.draft.find_each do |character|
    character.photos.pending.update_all(approved_at: Time.current)
    character.reload.approve!
  end

  # force: runda je možda već otvorena (ponovni seed) — novi likovi ulaze odmah; prva runda = bez imuniteta
  round = Rounds::Open.call(season: season, force: true)
  puts "Sezona: #{season.name}, runda #{round&.number} (#{round&.status}), u vili: #{Character.in_show.count}"
end
