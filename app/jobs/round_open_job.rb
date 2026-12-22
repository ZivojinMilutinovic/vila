class RoundOpenJob
  include Sidekiq::Job
  sidekiq_options queue: :low, retry: 3

  def perform
    Rounds::Open.call
  end
end
