# 24 oglasa po strani (deljivo sa 2/3/4 kolone grida).
# pagy >= 43: globalni default je Pagy::OPTIONS (Pagy::DEFAULT je legacy ljuska BEZ
# :limit/:items ključeva — zato je stari guarded initializer bio TIHI NO-OP i davao 20/strani).
# Namerno PUCA ako nijedan poznati API ne postoji; dodatni pojasevi: pagy poziv u
# ListingsController šalje limit: 24 eksplicitno, a spec broji kartice (seo_spec, A31).
#
# Migracija na pagy 43 API je URAĐENA (29.07.2026): Pagy::Backend -> Pagy::Method
# (ApplicationController), Pagy::Frontend uklonjen (ApplicationHelper), pagy_nav -> @pagy.series_nav
# (listings/index). Stari moduli NE postoje u 43 — nema legacy ljuski.
if defined?(Pagy::OPTIONS)                                    # pagy >= 43
  Pagy::OPTIONS[:limit] = 24
elsif defined?(Pagy::DEFAULT) && Pagy::DEFAULT.key?(:limit)   # pagy 9-42
  Pagy::DEFAULT[:limit] = 24
elsif defined?(Pagy::DEFAULT) && Pagy::DEFAULT.key?(:items)   # pagy <= 8
  Pagy::DEFAULT[:items] = 24
else
  raise "pagy #{defined?(Pagy::VERSION) ? Pagy::VERSION : '?'}: nepoznat config API " \
        "(nema Pagy::OPTIONS ni Pagy::DEFAULT[:limit/:items]). " \
        "DEFAULT=#{defined?(Pagy::DEFAULT) ? Pagy::DEFAULT.inspect : 'ne postoji'} — " \
        "proveri upgrade guide pagy gema i ažuriraj ovaj initializer."
end
