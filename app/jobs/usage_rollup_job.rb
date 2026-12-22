# Dnevni pregled troška modela za admina (ADMIN_EMAIL): poruke, tokeni, centi, odnos prema budžetu.
# Bez ADMIN_EMAIL samo upiše red u log.
class UsageRollupJob
  include Sidekiq::Job
  sidekiq_options queue: :low, retry: 1

  def perform(day = Date.yesterday.to_s)
    day = Date.parse(day.to_s)
    scope = UsageDay.where(day: day)
    totals = { users: scope.count, messages: scope.sum(:messages_count), prompt_tokens: scope.sum(:prompt_tokens),
               completion_tokens: scope.sum(:completion_tokens), cost_cents: scope.sum(:cost_cents).to_f.round(2) }
    Rails.logger.info("[USAGE] #{day}: #{totals.to_json}")
    AdminMailer.daily_usage(day, totals).deliver_later if ENV["ADMIN_EMAIL"].present?
  end
end
