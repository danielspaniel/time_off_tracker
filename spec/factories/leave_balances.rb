FactoryBot.define do
  factory :leave_balance do
    user
    leave_type { :vacation }
    year { Date.current.year }
    total_days { 15 }
    used_days { 0 }
  end
end
