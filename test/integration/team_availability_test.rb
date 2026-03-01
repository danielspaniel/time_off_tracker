require "test_helper"

class TeamAvailabilityTest < ActionDispatch::IntegrationTest
  before do
    @company = create(:company)
    @manager = create(:user, company: @company, role: :manager, first_name: "Mgr", last_name: "Avail")
    @employee1 = create(:user, company: @company, role: :employee, manager: @manager, first_name: "Emp", last_name: "One")
    @employee2 = create(:user, company: @company, role: :employee, manager: @manager, first_name: "Emp", last_name: "Two")

    @other_company = create(:company)
    @other_employee = create(:user, company: @other_company, role: :employee)
  end

  describe "manager access" do
    it "returns teammates with overlapping time off" do
      create(:time_off_request, user: @employee1,
             start_date: Date.tomorrow, end_date: Date.tomorrow + 3.days, status: :pending)
      sign_in @manager
      get team_availability_time_off_requests_path(
        start_date: Date.tomorrow.to_s,
        end_date: (Date.tomorrow + 3.days).to_s
      ), as: :json
      assert_response :success
      results = JSON.parse(response.body)
      names = results.map { |r| r["name"] }
      assert_includes names, @employee1.full_name
    end

    it "excludes own requests" do
      create(:time_off_request, user: @manager,
             start_date: Date.tomorrow, end_date: Date.tomorrow + 3.days, status: :pending)
      sign_in @manager
      get team_availability_time_off_requests_path(
        start_date: Date.tomorrow.to_s,
        end_date: (Date.tomorrow + 3.days).to_s
      ), as: :json
      results = JSON.parse(response.body)
      names = results.map { |r| r["name"] }
      refute_includes names, @manager.full_name
    end

    it "excludes denied requests" do
      create(:time_off_request, user: @employee1,
             start_date: Date.tomorrow, end_date: Date.tomorrow + 3.days, status: :denied)
      sign_in @manager
      get team_availability_time_off_requests_path(
        start_date: Date.tomorrow.to_s,
        end_date: (Date.tomorrow + 3.days).to_s
      ), as: :json
      results = JSON.parse(response.body)
      assert_equal [], results
    end

    it "returns empty array with missing dates" do
      sign_in @manager
      get team_availability_time_off_requests_path, as: :json
      assert_response :success
      assert_equal [], JSON.parse(response.body)
    end
  end

  describe "employee access" do
    it "only sees via policy scope (coworker not visible)" do
      create(:time_off_request, user: @employee2,
             start_date: Date.tomorrow, end_date: Date.tomorrow + 3.days, status: :pending)
      sign_in @employee1
      get team_availability_time_off_requests_path(
        start_date: Date.tomorrow.to_s,
        end_date: (Date.tomorrow + 3.days).to_s
      ), as: :json
      results = JSON.parse(response.body)
      names = results.map { |r| r["name"] }
      refute_includes names, @employee2.full_name
    end
  end

  describe "cross-company isolation" do
    it "does not return other company employees" do
      create(:time_off_request, user: @other_employee,
             start_date: Date.tomorrow, end_date: Date.tomorrow + 3.days, status: :pending)
      sign_in @manager
      get team_availability_time_off_requests_path(
        start_date: Date.tomorrow.to_s,
        end_date: (Date.tomorrow + 3.days).to_s
      ), as: :json
      results = JSON.parse(response.body)
      names = results.map { |r| r["name"] }
      refute_includes names, @other_employee.full_name
    end
  end
end
