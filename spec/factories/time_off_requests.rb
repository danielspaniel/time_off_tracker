FactoryBot.define do
  factory :time_off_request do
    start_date { Date.tomorrow }
    end_date { Date.tomorrow + 2.days }
    reason { "Taking a break" }
    status { :pending }
    leave_type { :vacation }
    user
  end
end
