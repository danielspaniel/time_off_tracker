FactoryBot.define do
  factory :time_off_request do
    start_date { "2026-02-27" }
    end_date { "2026-02-27" }
    reason { "MyText" }
    status { 1 }
    leave_type { 1 }
    user { nil }
  end
end
