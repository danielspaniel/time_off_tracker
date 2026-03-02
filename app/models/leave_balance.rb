class LeaveBalance < ApplicationRecord
  belongs_to :user

  enum :leave_type, { vacation: 0, sick: 1, personal: 2 }

  validates :leave_type, :year, :total_days, :used_days, presence: true
  validates :leave_type, uniqueness: { scope: [ :user_id, :year ] }
  validates :total_days, :used_days, numericality: { greater_than_or_equal_to: 0 }

  scope :for_year, ->(year) { where(year: year) }

  def remaining_days
    total_days - used_days
  end

  def self.create_defaults_for(user, year: Date.current.year)
    leave_types.each do |type, _|
      user.leave_balances.create!(
        leave_type: type, year: year,
        total_days: default_total_days(type), used_days: 0
      )
    end
  end

  def self.for_user_year(user, year)
    where(user: user, year: year).order(:leave_type)
  end

  def self.default_total_days(leave_type)
    case leave_type.to_s
    when "vacation" then 15
    when "sick" then 10
    when "personal" then 5
    else 0
    end
  end
end
