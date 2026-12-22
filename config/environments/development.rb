require "active_support/core_ext/integer/time"

Rails.application.configure do
  # Settings specified here will take precedence over those in config/application.rb.

  # Make code changes take effect immediately without server restart.
  config.enable_reloading = true

  # Do not eager load code on boot.
  config.eager_load = false

  # Show full error reports.
  config.consider_all_requests_local = true

  # Enable server timing.
  config.server_timing = true

  # Enable/disable Action Controller caching. By default Action Controller caching is disabled.
  # Run rails dev:cache to toggle Action Controller caching.
  if Rails.root.join("tmp/caching-dev.txt").exist?
    config.action_controller.perform_caching = true
    config.action_controller.enable_fragment_cache_logging = true
    config.public_file_server.headers = { "cache-control" => "public, max-age=#{2.days.to_i}" }
  else
    config.action_controller.perform_caching = false
  end

  # Change to :null_store to avoid any caching.
  config.cache_store = :memory_store

  # Store uploaded files on the local file system (see config/storage.yml for options).
  config.active_storage.service = :local

  # Don't care if the mailer can't send.
  config.action_mailer.raise_delivery_errors = false

  # Mejl se u dev-u renderuje ali NIGDE ne šalje. Sadržaj vidiš kao `[EMAIL][DEV]` u logu
  # (ApplicationMailer#log_dev_copy), a linkove za potvrdu/reset i kao žutu traku na ekranu.
  config.action_mailer.delivery_method = :test
  config.action_mailer.perform_deliveries = true

  # Pregled šablona u browseru: http://localhost:3000/rails/mailers
  # (podrazumevana putanja je test/mailers/previews — projekat koristi RSpec)
  config.action_mailer.preview_paths << Rails.root.join("spec/mailers/previews").to_s

  # PRAVI SMTP u lokalu — uključuje se samo ako je SMTP_ADDRESS postavljen, pa podrazumevano
  # ponašanje (gore: :test + [EMAIL][DEV] log) ostaje netaknuto za onoga ko ne diže Mailpit.
  #   docker compose up -d mailpit
  #   SMTP_ADDRESS=127.0.0.1 bin/rails s        # i isto za: bundle exec sidekiq
  #   sanduče -> http://localhost:8025
  # KORISTI 127.0.0.1, NE `localhost`: `localhost` ide prvo na ::1, a Docker Desktop proxy
  # ume da prihvati IPv6 vezu i da je ne prosledi — Net::SMTP onda visi na čekanju pozdrava
  # i puca sa `Net::ReadTimeout` posle 5 s.
  # Istim prekidačem se testira i stvarni provajder (Resend: SMTP_PORT=465 + SMTP_PASSWORD).
  if ENV["SMTP_ADDRESS"].present?
    # .presence, ne fetch: prazan `SMTP_PORT=` u .env je string, ne odsutan ključ
    smtp_port = Integer(ENV["SMTP_PORT"].presence || 1025)

    config.action_mailer.delivery_method = :smtp
    # Namerno true: ako Mailpit nije podignut, hoćeš da grešku VIDIŠ (u Sidekiq logu),
    # a ne da mejl tiho nestane.
    config.action_mailer.raise_delivery_errors = true
    config.action_mailer.smtp_settings = {
      address: ENV["SMTP_ADDRESS"],
      port: smtp_port,
      domain: "localhost",
      user_name: ENV["SMTP_USER_NAME"].presence,
      password: ENV["SMTP_PASSWORD"].presence,
      authentication: (:plain if ENV["SMTP_PASSWORD"].present?),
      # Mailpit je čist SMTP bez TLS-a; 465 je implicitni TLS (Resend)
      enable_starttls_auto: ENV["SMTP_PASSWORD"].present? && smtp_port != 465,
      tls: smtp_port == 465,
      # Mail gem podrazumevano daje 5 s; kroz Docker proxy prvi pozdrav ume da kasni
      open_timeout: 10,
      read_timeout: 10
    }
  end

  # Make template changes take effect immediately.
  config.action_mailer.perform_caching = false

  # Set localhost to be used by links generated in mailer templates.
  config.action_mailer.default_url_options = { host: "localhost", port: 3000 }

  # Print deprecation notices to the Rails logger.
  config.active_support.deprecation = :log

  # Raise an error on page load if there are pending migrations.
  config.active_record.migration_error = :page_load

  # Highlight code that triggered database queries in logs.
  config.active_record.verbose_query_logs = true

  # Append comments with runtime information tags to SQL queries in logs.
  config.active_record.query_log_tags_enabled = true

  # Highlight code that enqueued background job in logs.
  config.active_job.verbose_enqueue_logs = true

  # Highlight code that triggered redirect in logs.
  config.action_dispatch.verbose_redirect_logs = true

  # Suppress logger output for asset requests.
  config.assets.quiet = true

  # Raises error for missing translations.
  # config.i18n.raise_on_missing_translations = true

  # Annotate rendered view with file names.
  config.action_view.annotate_rendered_view_with_filenames = true

  # Uncomment if you wish to allow Action Cable access from any origin.
  # config.action_cable.disable_request_forgery_protection = true

  # Raise error when a before_action's only/except options reference missing actions.
  config.action_controller.raise_on_missing_callback_actions = true

  # Apply autocorrection by RuboCop to files generated by `bin/rails generate`.
  # config.generators.apply_rubocop_autocorrect_after_generate!
end
