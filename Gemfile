source "https://rubygems.org"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 8.1.3"
# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem "propshaft"
# Use postgresql as the database for Active Record
gem "pg", "~> 1.1"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"
# Use JavaScript with ESM import maps [https://github.com/rails/importmap-rails]
gem "importmap-rails"
# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem "turbo-rails"
# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem "stimulus-rails"

# --- vila stack (isti kostur kao odvlasnika, bez PostGIS/blackliste/OTP/videa) ---
gem "redis"
gem "sidekiq"                      # pozadinski poslovi: LLM odgovori, generisanje likova, nedeljni ciklus
gem "sidekiq-cron"                 # cron raspored (config/sidekiq_schedule.yml): runde, eliminacije, čišćenje
gem "bcrypt", "~> 3.1"             # has_secure_password
gem "rack-attack"                  # rate limiting — prijava, registracija, slanje poruka
gem "pagy"                         # paginacija (admin liste)
gem "aws-sdk-s3", require: false   # ActiveStorage na Cloudflare R2 u produkciji
gem "omniauth-google-oauth2"       # prijava Google nalogom
gem "omniauth-rails_csrf_protection" # OBAVEZNO uz omniauth: request faza postaje POST-only
gem "sentry-ruby"                  # greške u produkciji (config/initializers/sentry.rb; bez DSN-a je isključen)
gem "sentry-rails"
gem "sentry-sidekiq"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ windows jruby ]

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Add HTTP asset caching/compression and X-Sendfile acceleration to Puma [https://github.com/basecamp/thruster/]
gem "thruster", require: false

# Use Active Storage variants [https://guides.rubyonrails.org/active_storage_overview.html#transforming-images]
gem "image_processing", "~> 1.2"

group :development, :test do
  # Tajne iz .env (fajl je već u .gitignore). U produkciji ENV postavlja deploy, ne ovaj gem.
  gem "dotenv-rails"

  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"

  gem "rspec-rails"
  gem "factory_bot_rails"

  # Audits gems for known security defects (use config/bundler-audit.yml to ignore issues)
  gem "bundler-audit", require: false

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem "brakeman", require: false

  # Omakase Ruby styling [https://github.com/rails/rubocop-rails-omakase/]
  gem "rubocop-rails-omakase", require: false
end

group :test do
  # Test koji pokuša da izađe na mrežu (LLM, slike) PADA, a ne troši pare — v. spec/support/webmock.rb
  gem "webmock"
end

group :development do
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console"

  # Deploy na Hetzner (config/deploy.yml). U :development grupi namerno — BUNDLE_WITHOUT=development
  # u Dockerfile-u ga drži van produkcijske slike; pokreće se sa Maca kroz bin/kamal.
  gem "kamal", require: false
end
