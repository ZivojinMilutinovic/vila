require "spec_helper"
ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
abort("The Rails environment is running in production mode!") if Rails.env.production?
require "rspec/rails"

Sidekiq.testing!(:fake)

begin
  ActiveRecord::Migration.maintain_test_schema!
rescue ActiveRecord::PendingMigrationError => e
  abort e.to_s.strip
end

Dir[Rails.root.join("spec/support/**/*.rb")].sort.each { |f| require f }

RSpec.configure do |config|
  config.fixture_paths = [ Rails.root.join("spec/fixtures") ]
  config.use_transactional_fixtures = true
  config.infer_spec_type_from_file_location!
  config.filter_rails_from_backtrace!
  config.include FactoryBot::Syntax::Methods
  config.include AuthHelpers, type: :request
  config.include ActiveJob::TestHelper
  # `travel` / `travel_to` / `freeze_time`; `travel_back` posle svakog primera
  config.include ActiveSupport::Testing::TimeHelpers
  config.after { travel_back }

  # Planovi su podaci (seeds), ne fixture — svaki test ih očekuje. Transakcione fixture ih vraćaju posle svakog primera,
  # pa se prave pre svakog (idempotentno, dva INSERT-a).
  config.before(:each) do
    Plan.ensure_defaults!
    Sidekiq::Worker.clear_all
    ActionMailer::Base.deliveries.clear
    ActiveJob::Base.queue_adapter.enqueued_jobs.clear if ActiveJob::Base.queue_adapter.respond_to?(:enqueued_jobs)
  end
end
