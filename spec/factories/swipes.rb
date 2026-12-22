FactoryBot.define do
  factory :swipe do
    user
    character
    direction { :like }
    matched { false }
  end
end
