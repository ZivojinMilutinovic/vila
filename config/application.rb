require_relative "boot"

require "rails"
# Pick the frameworks you want:
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "active_storage/engine"
require "action_controller/railtie"
require "action_mailer/railtie"
# require "action_mailbox/engine"
# require "action_text/engine"
require "action_view/railtie"
require "action_cable/engine"
# require "rails/test_unit/railtie"   # RSpec

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Vila
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Show (nedeljni ciklus: runde, eliminacija nedeljom u 20 h) živi u JEDNOJ vremenskoj zoni —
    # onoj iz koje osnivač vodi sezonu. Sve ostalo (poruke, glasanje) se prikazuje u istoj zoni.
    config.time_zone = "Belgrade"

    # UI je SAMO na engleskom (odluka osnivača 07.10.2026: strano tržište, srpski se ne gura).
    # Svi tekstovi su ipak u config/locales/en.yml — drugi jezik je prevod, ne rebuild.
    config.i18n.default_locale = :en
    config.i18n.available_locales = [ :en ]

    # Sidekiq i za ActiveJob (mejlovi) — naši poslovi su `include Sidekiq::Job` direktno (kao u odvlasnika)
    config.active_job.queue_adapter = :sidekiq
    config.action_mailer.deliver_later_queue_name = "mailers"
    config.action_mailer.delivery_job = "MailerDeliveryJob"

    # RSpec umesto minitest-a; sistemski testovi se ne generišu
    config.generators.system_tests = nil
    config.generators do |g|
      g.test_framework :rspec, fixtures: false, view_specs: false, helper_specs: false, routing_specs: false
      g.factory_bot dir: "spec/factories"
    end
  end
end
