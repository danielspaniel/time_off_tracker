FactoryBot.define do
  factory :request_response do
    status { :approved }
    comment { "Looks good, enjoy your time off!" }
    time_off_request
    user
  end
end
