# Isporuka mejlova sa OGRANIČENIM brojem pokušaja.
#
# Sidekiq podrazumevano pokušava 25 puta kroz ~21 dan. Za mejl je to pogrešno: pokušaj koji
# uspe posle nekoliko sati isporuči zastareo sadržaj — kod reseta lozinke i potvrde emaila
# token važi 2 h, pa korisnik dobije MRTAV link (upravo se videlo kad je Mailpit bio nedostupan:
# job je pao na Net::ReadTimeout i stigao 8 minuta kasnije).
#
# 5 pokušaja = odustajanje za ~15–20 minuta: dovoljno da preživi kratak ispad SMTP-a, a prekratko
# da isporuči istekao link. Neisporučeni mejl ostaje u Sidekiq „Dead" redu za uvid.
class MailerDeliveryJob < ActionMailer::MailDeliveryJob
  sidekiq_options retry: 5
end
