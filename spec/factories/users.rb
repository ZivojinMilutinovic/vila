FactoryBot.define do
  factory :user do
    sequence(:email) { |n| "user#{n}@example.com" }
    password { "password123" }
    role { :member }
    status { :active }
    nickname { "Sam" }
    age_confirmed_at { Time.current }
    onboarded_at { Time.current }
    terms_version { Legal.terms_version }
    terms_accepted_at { Time.current }
    vibe { { "tags" => %w[humor music nightlife], "answers" => { "friday" => "out" } } }

    trait :admin do
      role { :admin }
    end

    # Tek registrovan: nije prošao kviz (ni 18+ ako je Google)
    trait :fresh do
      onboarded_at { nil }
      vibe { {} }
    end

    trait :google do
      password { nil }
      sequence(:google_uid) { |n| "google-#{n}" }
      age_confirmed_at { nil }
      onboarded_at { nil }
    end

    trait :plus do
      after(:create) { |user| Subscription.grant!(user: user, plan: Plan.plus, days: 30) }
    end
  end
end
