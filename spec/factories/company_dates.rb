FactoryBot.define do
  factory :company_date do
    company
    date { Date.current + 30.days }
    name { "Company Holiday" }
    date_type { :holiday }

    trait :holiday do
      date_type { :holiday }
      name { "Holiday" }
    end

    trait :blackout do
      date_type { :blackout }
      name { "Blackout Period" }
    end
  end
end
