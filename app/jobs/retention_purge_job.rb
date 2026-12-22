class RetentionPurgeJob
  include Sidekiq::Job
  sidekiq_options queue: :low, retry: 1

  def perform
    result = Retention::Purger.call
    Rails.logger.info("[RETENTION] #{result.to_json}")
  end
end
