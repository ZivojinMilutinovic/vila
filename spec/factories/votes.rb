FactoryBot.define do
  factory :vote do
    user
    character
    round
    voted_on { Date.current }
  end
end
