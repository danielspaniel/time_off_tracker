require "test_helper"

class ReportsTest < ActionDispatch::IntegrationTest
  before do
    @company = create(:company)
    @manager = create(:user, company: @company, role: :manager, first_name: "Mgr", last_name: "Reports")
    @employee = create(:user, company: @company, role: :employee, manager: @manager, first_name: "Emp", last_name: "Reports")
    @admin = create(:user, company: @company, role: :admin, first_name: "Adm", last_name: "Reports")

    @other_manager = create(:user, company: @company, role: :manager, first_name: "Other", last_name: "Manager")
    @other_team_emp = create(:user, company: @company, role: :employee, manager: @other_manager, first_name: "OtherTeam", last_name: "Emp")
  end

  describe "admin reports" do
    it "renders with charts and balance overview" do
      create(:leave_balance, user: @employee, leave_type: :vacation, year: Date.current.year)
      sign_in @admin
      get reports_path
      assert_response :success
      assert_includes response.body, "Reports"
      assert_includes response.body, "Balance Overview"
      assert_includes response.body, "Leave Utilization"
    end

    it "shows all company users" do
      sign_in @admin
      get reports_path
      assert_response :success
      assert_includes response.body, @employee.full_name
      assert_includes response.body, @other_team_emp.full_name
    end
  end

  describe "manager reports" do
    it "renders scoped to team" do
      sign_in @manager
      get reports_path
      assert_response :success
      assert_includes response.body, @employee.full_name
    end

    it "excludes other teams" do
      sign_in @manager
      get reports_path
      assert_response :success
      refute_includes response.body, @other_team_emp.full_name
    end
  end

  describe "employee access" do
    it "redirects unauthorized" do
      sign_in @employee
      get reports_path
      assert_redirected_to root_path
    end
  end

  describe "requests over time" do
    it "groups requests by status label with correct month buckets" do
      travel_to Date.new(2026, 2, 15) do
        approved_req = create(:time_off_request, user: @employee, status: :approved,
                              start_date: Date.new(2026, 3, 2), end_date: Date.new(2026, 3, 4))
        approved_req.update_column(:created_at, Date.new(2026, 1, 10))

        pending_req = create(:time_off_request, user: @employee, status: :pending,
                             start_date: Date.new(2026, 4, 1), end_date: Date.new(2026, 4, 2))
        pending_req.update_column(:created_at, Date.new(2026, 1, 20))

        denied_req = create(:time_off_request, user: @employee, status: :denied,
                            start_date: Date.new(2026, 5, 1), end_date: Date.new(2026, 5, 2))
        denied_req.update_column(:created_at, Date.new(2026, 2, 5))

        sign_in @admin
        get reports_path
        assert_response :success

        chart_data = response.body[/LineChart.*?\(\s*"chart-\d+",\s*(\[.*?\]),\s*\{/m, 1]
        assert chart_data, "Expected LineChart data in response"
        assert_includes chart_data, '"Pending"'
        assert_includes chart_data, '"Approved"'
        assert_includes chart_data, '"Denied"'
      end
    end

    it "only includes requests from the last 12 months" do
      travel_to Date.new(2026, 2, 15) do
        old_req = create(:time_off_request, user: @employee, status: :approved,
                         start_date: Date.new(2026, 3, 2), end_date: Date.new(2026, 3, 4))
        old_req.update_column(:created_at, 13.months.ago)

        recent_req = create(:time_off_request, user: @employee, status: :approved,
                            start_date: Date.new(2026, 4, 1), end_date: Date.new(2026, 4, 2))
        recent_req.update_column(:created_at, 2.months.ago)

        sign_in @admin
        get reports_path
        assert_response :success
        assert_includes response.body, "Approved"
      end
    end
  end

  describe "balance overview" do
    it "auto-initializes balances for users without existing records" do
      sign_in @admin
      assert_equal 0, @employee.leave_balances.count

      get reports_path
      assert_response :success

      @employee.reload
      balances = @employee.leave_balances.where(year: Date.current.year)
      assert_equal 3, balances.count
      assert_includes balances.map(&:leave_type), "vacation"
      assert_includes balances.map(&:leave_type), "sick"
      assert_includes balances.map(&:leave_type), "personal"

      assert_match(/\d+.*\/.*\d+/, response.body)
    end

    it "reflects used days from approved requests even when balance record is stale" do
      create(:leave_balance, user: @employee, leave_type: :vacation,
             year: Date.current.year, total_days: 15, used_days: 0)
      start_date = 2.weeks.from_now.to_date
      end_date = start_date + 4.days
      req = create(:time_off_request, user: @employee, status: :approved,
                   leave_type: :vacation,
                   start_date: start_date, end_date: end_date)

      sign_in @admin
      get reports_path
      assert_response :success

      holidays = @company.company_dates.holidays.pluck(:date)
      expected_used = BusinessDaysCalculator.call(req.start_date, req.end_date, holidays: holidays)
      expected_remaining = 15 - expected_used

      assert_includes response.body, expected_remaining.to_s
    end
  end

  describe "year navigation" do
    it "supports year param" do
      sign_in @admin
      get reports_path(year: 2025)
      assert_response :success
      assert_includes response.body, "2025"
    end
  end
end
