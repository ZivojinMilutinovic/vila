# Admin „Generate N characters" — likovi nastaju kao draft i čekaju odobrenje.
class CharacterFactoryJob
  include Sidekiq::Job
  sidekiq_options queue: :low, retry: 1

  MAX_PER_RUN = 20

  def perform(count)
    Characters::Factory.generate!(count.to_i.clamp(1, MAX_PER_RUN))
  end
end
