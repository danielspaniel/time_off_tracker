# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

puts "Clearing existing data..."
RequestResponse.destroy_all
TimeOffRequest.destroy_all
User.destroy_all
Company.destroy_all

puts "Creating Company..."
company = Company.create!(name: "Dunder Mifflin")

puts "Creating Admin..."
admin = User.create!(
  email: "admin@example.com",
  password: "password123",
  first_name: "Admin",
  last_name: "User",
  department: "HR",
  role: :admin,
  company: company
)

puts "Creating Manager..."
manager = User.create!(
  email: "manager@example.com",
  password: "password123",
  first_name: "Michael",
  last_name: "Scott",
  department: "Sales",
  role: :manager,
  company: company
)

puts "Creating Employees..."
employee1 = User.create!(
  email: "employee1@example.com",
  password: "password123",
  first_name: "Jim",
  last_name: "Halpert",
  department: "Sales",
  role: :employee,
  manager: manager,
  company: company
)

employee2 = User.create!(
  email: "employee2@example.com",
  password: "password123",
  first_name: "Pam",
  last_name: "Beesly",
  department: "Sales",
  role: :employee,
  manager: manager,
  company: company
)

puts "Creating Time Off Requests..."

# Pending request
TimeOffRequest.create!(
  user: employee1,
  start_date: 1.week.from_now,
  end_date: 2.weeks.from_now,
  leave_type: :vacation,
  status: :pending,
  reason: "Going to Hawaii"
)

# Approved request
approved_request = TimeOffRequest.create!(
  user: employee2,
  start_date: 1.month.from_now,
  end_date: 1.month.from_now + 3.days,
  leave_type: :personal,
  status: :approved,
  reason: "Moving apartments"
)

RequestResponse.create!(
  time_off_request: approved_request,
  user: manager,
  status: :approved,
  comment: "Have a good move!"
)

# Denied request
denied_request = TimeOffRequest.create!(
  user: employee1,
  start_date: Date.tomorrow,
  end_date: Date.tomorrow + 1.day,
  leave_type: :sick,
  status: :denied,
  reason: "Need some rest"
)

RequestResponse.create!(
  time_off_request: denied_request,
  user: manager,
  status: :denied,
  comment: "Too short notice, we have a big presentation."
)

puts "Creating Leave Balances..."
[admin, manager, employee1, employee2].each do |user|
  LeaveBalance.for_user_year(user, Date.current.year)
end

puts "Deducting balances for approved requests..."
TimeOffRequest.approved.each do |req|
  holidays = CompanyDate.where(company: req.user.company)
                        .holidays
                        .where(date: req.start_date..req.end_date)
                        .pluck(:date)
  days = BusinessDaysCalculator.call(req.start_date, req.end_date, holidays: holidays)
  next if days.zero?

  balance = LeaveBalance.find_by(user: req.user, leave_type: req.leave_type, year: req.start_date.year)
  balance&.increment!(:used_days, days)
end

puts "Done! Seeded 1 Admin, 1 Manager, 2 Employees, and 3 Requests."
