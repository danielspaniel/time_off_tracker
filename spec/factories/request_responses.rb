FactoryBot.define do
  factory :request_response do
    status { 1 }
    comment { "MyText" }
    time_off_request { nil }
    user { nil }
  end
end
