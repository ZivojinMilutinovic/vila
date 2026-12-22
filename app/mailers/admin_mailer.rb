class AdminMailer < ApplicationMailer
  # Dnevni pregled troška modela (UsageRollupJob) — samo tekst, bez ličnih podataka
  def daily_usage(day, totals)
    return if ENV["ADMIN_EMAIL"].blank?

    @day = day
    @totals = totals
    @budget_cents = Ai::Budget.limit_cents
    mail to: ENV["ADMIN_EMAIL"], subject: "vila usage #{day}: #{totals[:messages]} messages, #{'%.2f' % (totals[:cost_cents].to_f / 100)} $"
  end
end
