require "active_support/core_ext/integer/time"

Rails.application.configure do
  # Settings specified here will take precedence over those in config/application.rb.

  # Code is not reloaded between requests.
  config.enable_reloading = false

  # Eager load code on boot for better performance and memory savings (ignored by Rake tasks).
  config.eager_load = true

  # Full error reports are disabled.
  config.consider_all_requests_local = false

  # Turn on fragment caching in view templates.
  config.action_controller.perform_caching = true

  # Cache assets for far-future expiry since they are all digest stamped.
  config.public_file_server.headers = { "cache-control" => "public, max-age=#{1.year.to_i}" }

  # Enable serving of images, stylesheets, and JavaScripts from an asset server.
  # config.asset_host = "http://assets.example.com"

  # Slike i video idu na Cloudflare R2 (config/storage.yml). Kontejner je efemeran —
  # lokalni disk bi nestao pri svakom deploy-u.
  config.active_storage.service = :r2

  # Assume all access to the app is happening through a SSL-terminating reverse proxy.
  config.assume_ssl = true

  # Force all access to the app over SSL, use Strict-Transport-Security, and use secure cookies.
  config.force_ssl = true

  # Skip http-to-https redirect for the default health check endpoint.
  # config.ssl_options = { redirect: { exclude: ->(request) { request.path == "/up" } } }

  # Log to STDOUT with the current request id as a default log tag.
  config.log_tags = [ :request_id ]
  config.logger   = ActiveSupport::TaggedLogging.logger(STDOUT)

  # Change to "debug" to log everything (including potentially personally-identifiable information!).
  config.log_level = ENV.fetch("RAILS_LOG_LEVEL", "info")

  # Prevent health checks from clogging up the logs.
  config.silence_healthcheck_path = "/up"

  # Don't log any deprecations.
  config.active_support.report_deprecations = false

  # Keš u Redis-u (isti koji već drži Sidekiq): Rack::Attack brojači i fragment keš moraju da budu
  # deljeni između Puma procesa i da prežive deploy — podrazumevani FileStore je bio po kontejneru i
  # niko ga nije čistio. `expires_in` je obavezan: Redis je `noeviction` (v. deploy.yml), pa keš bez
  # roka može da ga napuni i blokira upis Sidekiq poslova.
  config.cache_store = :redis_cache_store, {
    url: ENV.fetch("REDIS_URL") { "redis://localhost:6379/1" },
    namespace: "cache",
    expires_in: 1.day,
    error_handler: ->(method:, returning:, exception:) {
      Rails.logger.warn("cache #{method}: #{exception.class} #{exception.message}")
    }
  }

  # Replace the default in-process and non-durable queuing backend for Active Job.
  # config.active_job.queue_adapter = :resque

  # Ignore bad email addresses and do not raise email delivery errors.
  # Set this to true and configure the email server for immediate delivery to raise delivery errors.
  # --- Email isporuka (Blok 4.3) ---------------------------------------------------
  # Podrazumevano je Resend EU (smtp.resend.com:465, korisnik doslovno "resend", lozinka =
  # API ključ), ali je SVE preko ENV-a da promena provajdera ne dira kod.
  # SPF/DKIM/DMARC se vezuju za FINALNI domen — dok se domen ne odabere, SMTP_PASSWORD je
  # prazan i aplikacija namerno NE šalje ništa umesto da puca na svakom mejlu.
  smtp_password = ENV["SMTP_PASSWORD"].presence
  app_host = ENV["APP_HOST"].presence || "vila.example"

  config.action_mailer.default_url_options = { host: app_host, protocol: "https" }
  config.action_mailer.delivery_method = :smtp
  config.action_mailer.perform_deliveries = smtp_password.present?
  config.action_mailer.raise_delivery_errors = smtp_password.present?
  config.action_mailer.smtp_settings = {
    # .presence svuda: prazan ključ u .env nije isto što i odsutan ključ
    address: ENV["SMTP_ADDRESS"].presence || "smtp.resend.com",
    port: Integer(ENV["SMTP_PORT"].presence || 465),
    user_name: ENV["SMTP_USER_NAME"].presence || "resend",
    password: smtp_password,
    tls: true
  }

  # Enable locale fallbacks for I18n (makes lookups for any locale fall back to
  # the I18n.default_locale when a translation cannot be found).
  config.i18n.fallbacks = true

  # Do not dump schema after migrations.
  config.active_record.dump_schema_after_migration = false

  # Only use :id for inspections in production.
  config.active_record.attributes_for_inspect = [ :id ]

  # Zaštita od DNS rebinding / Host header napada: samo naš domen (i www, koji routes.rb
  # preusmerava na goli domen). kamal-proxy zove /up po IP-u, pa je health check izuzet.
  config.hosts = [ app_host, "www.#{app_host}" ]
  config.host_authorization = { exclude: ->(request) { request.path == "/up" } }
end
