FactoryBot.define do
  factory :character do
    sequence(:name) { |n| "Lena#{n}" }
    age { 26 }
    city { "Lisbon" }
    occupation { "barista who paints on weekends" }
    tagline { "Sarcastic, loyal, into music and nightlife." }
    bio { "Lena, 26, barista in Lisbon. Will judge your playlist." }
    selectivity { 3 }
    tier { :standard }
    status { :active }
    language { "en" }
    approved_at { Time.current }
    persona do
      { "traits" => %w[sarcastic sharp loyal], "writing_style" => "dry one-liners, lowercase",
        "interests" => %w[music nightlife humor], "dislikes" => [ "small talk" ], "red_flags" => [ "gets jealous fast" ],
        "backstory" => "Moved to the city two years ago." }
    end

    trait :draft do
      status { :draft }
      approved_at { nil }
    end

    trait :incoming do
      status { :incoming }
    end

    trait :top do
      tier { :top }
    end

    trait :eliminated do
      status { :eliminated }
      eliminated_at { Time.current }
    end

    trait :with_photo do
      after(:create) do |character|
        photo = character.photos.create!(kind: :profile, position: 0, approved_at: Time.current, caption: "Portrait")
        blob = Images::Generators::Fake.new.generate(character, scene: :portrait, seed: character.id)
        photo.image.attach(io: StringIO.new(blob.data), filename: blob.filename, content_type: blob.content_type)
      end
    end
  end
end
