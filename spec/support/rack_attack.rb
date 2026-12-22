# Rack::Attack u testu ima sopstveni prazan keš od početka (isti razlog kao u odvlasnika: Rack::Attack uzme keš pri
# PRVOM zahtevu i drži ga do kraja procesa). Limite proverava rate_limit_spec direktno.
RSpec.configure do |config|
  config.before(:suite) { Rack::Attack.cache.store = ActiveSupport::Cache::NullStore.new }
end
