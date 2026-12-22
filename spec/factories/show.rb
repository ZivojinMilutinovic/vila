FactoryBot.define do
  factory :season do
    sequence(:number) { |n| n }
    name { "Season #{number}" }
    status { :active }
    language { "en" }
    starts_on { Date.current }
  end

  # Runda tekuće nedelje, otvorena (ponedeljak 00:00 -> četvrtak 12:00 -> nedelja 20:00)
  factory :round do
    season
    sequence(:number) { |n| n }
    starts_at { Time.current.beginning_of_week(:monday) }
    danger_at { starts_at + 3.days + 12.hours }
    elimination_at { starts_at + 6.days + 20.hours }
    status { :open }
    eliminations_count { 1 }
  end

  factory :match do
    user
    character
    status { :active }
    affinity { 12 }

    after(:create) { |match| match.ensure_conversation! }
  end
end
