class ReportsController < ApplicationController
  before_action :require_manager_or_admin!

  def index
    @year = (params[:year] || Date.current.year).to_i
    scope = scoped_requests
    approved_scope = scope.approved

    @utilization_by_type = leave_utilization_by_type(approved_scope)
    @requests_over_time = requests_over_time(scope)
    @team_capacity = team_capacity_this_month(approved_scope)
    @avg_approval_time = average_approval_time(scope)
    @balance_overview = balance_overview
  end

  private

  def require_manager_or_admin!
    unless current_user.admin? || current_user.manager?
      redirect_to root_path, alert: "You are not authorized to perform this action."
    end
  end

  def scoped_requests
    base = TimeOffRequest.kept.joins(:user).where(users: { company_id: current_user.company_id })

    if current_user.manager?
      base.where(users: { id: current_user.id }).or(base.where(users: { manager_id: current_user.id }))
    else
      base
    end
  end

  def scoped_users
    base = User.where(company_id: current_user.company_id)

    if current_user.manager?
      base.where(id: current_user.id).or(base.where(manager_id: current_user.id))
    else
      base
    end
  end

  def leave_utilization_by_type(approved_scope)
    year_scope = approved_scope.where("time_off_requests.start_date >= ? AND time_off_requests.start_date <= ?",
                                       Date.new(@year, 1, 1), Date.new(@year, 12, 31))

    holidays = current_user.company.company_dates.holidays.pluck(:date)

    year_scope.group(:leave_type).count.transform_keys { |k| k.to_s.capitalize }.transform_values do |count|
      count
    end

    result = {}
    year_scope.each do |req|
      type = req.leave_type.capitalize
      days = BusinessDaysCalculator.call(req.start_date, req.end_date, holidays: holidays)
      result[type] = (result[type] || 0) + days
    end
    result
  end

  def requests_over_time(scope)
    statuses = TimeOffRequest.statuses.invert

    grouped = scope.where("time_off_requests.created_at >= ?", 12.months.ago)
                   .group(:status)
                   .group_by_month(:created_at, time_zone: false)
                   .count
                   .each_with_object({}) do |((status, month), count), hash|
                     label = (statuses[status] || status.to_s).capitalize
                     hash[label] ||= {}
                     hash[label][month] = count
                   end

    grouped.map { |name, data| { name: name, data: data } }
  end

  def team_capacity_this_month(approved_scope)
    month_start = Date.new(@year, Date.current.month, 1)
    month_end = month_start.end_of_month
    holidays = current_user.company.company_dates.holidays.for_range(month_start, month_end).pluck(:date)
    working_days = BusinessDaysCalculator.call(month_start, month_end, holidays: holidays)

    month_requests = approved_scope.where(
      "time_off_requests.start_date <= ? AND time_off_requests.end_date >= ?", month_end, month_start
    ).includes(:user)

    users_off = {}
    month_requests.each do |req|
      effective_start = [ req.start_date, month_start ].max
      effective_end = [ req.end_date, month_end ].min
      days = BusinessDaysCalculator.call(effective_start, effective_end, holidays: holidays)
      name = req.user.full_name
      users_off[name] = (users_off[name] || 0) + days
    end

    { working_days: working_days, users_off: users_off }
  end

  def average_approval_time(scope)
    resolved = scope.where(status: [ :approved, :denied ])
                    .where("time_off_requests.created_at >= ?", Date.new(@year, 1, 1))
                    .joins(:request_responses)

    return nil if resolved.empty?

    total_hours = resolved.sum do |req|
      response = req.request_responses.order(:created_at).first
      next 0 unless response
      (response.created_at - req.created_at) / 1.hour
    end

    count = resolved.count
    count > 0 ? (total_hours / count).round(1) : nil
  end

  BalanceEntry = Data.define(:leave_type, :total_days, :used_days) do
    def remaining_days
      total_days - used_days
    end
  end

  def balance_overview
    users = scoped_users.includes(:time_off_requests).order(:last_name, :first_name)
    balances_by_user = LeaveBalance.where(user_id: users.select(:id), year: @year).group_by(&:user_id)
    holidays = current_user.company.company_dates.holidays.pluck(:date)

    user_data = users.map do |user|
      balances = (balances_by_user[user.id] || []).index_by(&:leave_type)
      used = compute_used_days(user, holidays)
      { user: user, balances: balances, used: used }
    end

    # Step 3: Build view-ready structs (pure transform, no mutation)
    user_data.map do |entry|
      display_balances = entry[:balances].transform_values do |balance|
        used = entry[:used][balance.leave_type] || 0
        BalanceEntry.new(
          leave_type: balance.leave_type,
          total_days: balance.total_days,
          used_days: used
        )
      end
      { user: entry[:user], balances: display_balances }
    end
  end

  def compute_used_days(user, holidays)
    year_start = Date.new(@year, 1, 1)
    year_end = Date.new(@year, 12, 31)

    user.time_off_requests.kept.approved
        .where("start_date <= ? AND end_date >= ?", year_end, year_start)
        .each_with_object(Hash.new(0)) do |req, totals|
          effective_start = [ req.start_date, year_start ].max
          effective_end = [ req.end_date, year_end ].min
          days = BusinessDaysCalculator.call(effective_start, effective_end, holidays: holidays)
          totals[req.leave_type] += days
        end
  end
end
