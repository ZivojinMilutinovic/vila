# Prečice za QA iz terminala (isti servisi kao admin dugmad i cron).
namespace :vila do
  desc "Dodeli Plus korisniku: rake vila:plus[email@primer.com,30]"
  task :plus, [ :email, :days ] => :environment do |_t, args|
    user = User.find_by!(email: args[:email].to_s.strip.downcase)
    Subscription.grant!(user: user, plan: Plan.plus, days: (args[:days] || 30).to_i)
    puts "Plus do #{user.active_subscription.ends_at} za #{user.email}"
  end

  desc "Otvori rundu ove nedelje (ponedeljak)"
  task open_round: :environment do
    round = Rounds::Open.call
    puts round ? "Runda #{round.number}: #{round.status}, u vili #{Character.in_show.count}" : "Nema aktivne sezone"
  end

  desc "Objavi bottom 3 (četvrtak)"
  task danger: :environment do
    bottom = Rounds::Danger.call
    puts bottom ? "U opasnosti: #{bottom.map(&:name).join(', ')}" : "Nema otvorene runde"
  end

  desc "Eliminacija (nedelja 20h)"
  task eliminate: :environment do
    puts "Ispale: #{Rounds::Eliminate.call.map(&:name).join(', ').presence || 'niko'}"
  end

  desc "Generiši N likova kao nacrte: rake vila:generate[5]"
  task :generate, [ :count ] => :environment do |_t, args|
    Characters::Factory.generate!((args[:count] || 5).to_i)
    puts "Nacrta: #{Character.draft.count}"
  end

  desc "Dnevni trošak modela"
  task usage: :environment do
    puts "Danas: #{Ai::Budget.spent_cents.to_f.round(2)} c od #{Ai::Budget.limit_cents} c (#{Ai.provider.name})"
  end
end
