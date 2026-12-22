# Lokalno: docker-compose mapira Redis na 6381 (odvlasnika 6380). Produkcija: REDIS_URL iz deploy.yml.
redis_url = ENV.fetch("REDIS_URL") { "redis://localhost:6381/0" }

Sidekiq.configure_server do |config|
  config.redis = { url: redis_url }

  config.on(:startup) do
    schedule_file = Rails.root.join("config/sidekiq_schedule.yml")
    if File.exist?(schedule_file)
      Sidekiq::Cron::Job.load_from_hash!(YAML.load_file(schedule_file))
    end
  end
end

Sidekiq.configure_client do |config|
  config.redis = { url: redis_url }
end
