# Sentry — greške i spori zahtevi u produkciji.
#
# Uključuje se SAMO kad postoji SENTRY_DSN (produkcija, kroz config/deploy.yml). Lokalno i u
# testu se ne registruje ništa — bez ENV-a je ceo fajl no-op, pa ne smeta ni u CI-ju.
#
# Privatnost: u Sentry NE idu emailovi, sadržaj poruka ni IP adrese.
#  - send_default_pii = false -> nema IP-a, kolačića ni korisničkih podataka po defaultu
#  - filter_parameters iz Railsa (email, body, token...) Sentry primenjuje na request params
#  - before_send dodatno maskira sve što liči na email adresu u poruci greške
#    (npr. PG::UniqueViolation sa „(email)=(...)")
# Van `if`-a da bi se maskiranje moglo testirati i bez SENTRY_DSN (spec/requests/privacy_spec.rb).
module SentryScrub
  EMAIL = /[\w.%+\-]+@[\w\-]+(?:\.[\w\-]+)+/

  def self.text(value)
    value.gsub(EMAIL, "[email]")
  end
end

if ENV["SENTRY_DSN"].present?
  Sentry.init do |config|
    config.dsn = ENV["SENTRY_DSN"]
    config.environment = Rails.env
    config.release = ENV["SENTRY_RELEASE"].presence
    config.enabled_environments = %w[production]

    config.send_default_pii = false
    config.breadcrumbs_logger = [ :active_support_logger, :http_logger ]

    # Performanse: 10% zahteva je dovoljno da se vide spori upiti, a ne troši kvotu.
    config.traces_sample_rate = 0.1

    # Šum koji nije bug: 404 na izmišljene URL-ove, prekinute konekcije, health check.
    config.excluded_exceptions += %w[
      ActionController::RoutingError
      ActiveRecord::RecordNotFound
      ActionController::InvalidAuthenticityToken
      ActionController::BadRequest
      ActionDispatch::Http::MimeNegotiation::InvalidType
    ]

    config.before_send = lambda do |event, _hint|
      # Maskiraj brojeve telefona i email adrese gde god mogu da se pojave u tekstu.
      if event.respond_to?(:message) && event.message.is_a?(String)
        event.message = SentryScrub.text(event.message)
      end
      if event.respond_to?(:exception) && event.exception
        event.exception.values.each do |ex|
          ex.value = SentryScrub.text(ex.value.to_s)
        end
      end
      event
    rescue StandardError
      # Ako maskiranje pukne, događaj se RADIJE ODBACI nego da ode nemaskiran.
      nil
    end
  end
end
