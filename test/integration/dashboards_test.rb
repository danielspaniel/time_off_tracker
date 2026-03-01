require "test_helper"

class DashboardsTest < ActionDispatch::IntegrationTest
  before do
    @company = create(:company)
    @manager = create(:user, company: @company, role: :manager, first_name: "Manager", last_name: "Boss")
    @employee = create(:user, company: @company, role: :employee, manager: @manager, first_name: "Emp", last_name: "Loyee")
    @admin = create(:user, company: @company, role: :admin, first_name: "Admin", last_name: "Root")
  end

  describe "employee dashboard" do
    it "shows own requests" do
      create(:time_off_request, user: @employee, reason: "My vacation")
      sign_in @employee
      get root_path
      assert_response :success
      assert_includes response.body, "My Recent Requests"
    end

    it "does not show pending approvals section" do
      create(:time_off_request, user: @employee)
      sign_in @employee
      get root_path
      assert_response :success
      refute_includes response.body, "Pending Approvals"
    end
  end

  describe "manager dashboard" do
    it "sees pending approvals with employee name" do
      create(:time_off_request, user: @employee, status: :pending)
      sign_in @manager
      get root_path
      assert_response :success
      assert_includes response.body, "Pending Approvals"
      assert_includes response.body, @employee.full_name
    end
  end

  describe "admin dashboard" do
    it "sees pending approvals" do
      create(:time_off_request, user: @employee, status: :pending)
      sign_in @admin
      get root_path
      assert_response :success
      assert_includes response.body, "Pending Approvals"
    end
  end
end
