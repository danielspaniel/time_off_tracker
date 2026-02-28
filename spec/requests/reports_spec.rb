require 'rails_helper'

RSpec.describe "Reports", type: :request do
  before do
    @company = create(:company)
    @admin = create(:user, role: :admin, company: @company, first_name: "Ada", last_name: "Admin")
    @manager = create(:user, role: :manager, company: @company, first_name: "Mike", last_name: "Boss")
    @employee = create(:user, role: :employee, company: @company, manager: @manager, first_name: "Erin", last_name: "Worker")
  end

  describe "GET /reports" do
    context "as admin" do
      before { sign_in @admin }

      it "renders the reports page with charts and balance overview" do
        create(:leave_balance, user: @employee, leave_type: :vacation, year: Date.current.year, total_days: 15, used_days: 3)

        start_date = Date.current.next_occurring(:monday)
        create(:time_off_request, user: @employee, status: :approved, leave_type: :vacation,
               start_date: start_date, end_date: start_date + 2.days)

        get reports_path
        expect(response).to have_http_status(:success)
        expect(response.body).to include("Reports")
        expect(response.body).to include("Leave Utilization by Type")
        expect(response.body).to include("Requests Over Time")
        expect(response.body).to include("Team Capacity")
        expect(response.body).to include("Average Approval Time")
        expect(response.body).to include("Balance Overview")
        expect(response.body).to include(@employee.full_name)
      end

      it "shows all company users in balance overview" do
        get reports_path
        expect(response.body).to include(@admin.full_name)
        expect(response.body).to include(@manager.full_name)
        expect(response.body).to include(@employee.full_name)
      end
    end

    context "as manager" do
      before { sign_in @manager }

      it "renders the reports page scoped to team" do
        create(:time_off_request, user: @employee, status: :approved, leave_type: :sick,
               start_date: Date.current.next_occurring(:monday),
               end_date: Date.current.next_occurring(:monday) + 1.day)

        get reports_path
        expect(response).to have_http_status(:success)
        expect(response.body).to include("Reports")
        expect(response.body).to include(@employee.full_name)
      end

      it "does not include employees from other teams" do
        other_manager = create(:user, role: :manager, company: @company, first_name: "Other", last_name: "Manager")
        other_employee = create(:user, role: :employee, company: @company, manager: other_manager, first_name: "Other", last_name: "Employee")

        get reports_path
        expect(response.body).not_to include("Other Employee")
      end
    end

    context "as employee" do
      before { sign_in @employee }

      it "redirects with unauthorized" do
        get reports_path
        expect(response).to redirect_to(root_path)
      end
    end

    context "year navigation" do
      before { sign_in @admin }

      it "supports year parameter" do
        get reports_path(year: 2025)
        expect(response).to have_http_status(:success)
        expect(response.body).to include("Reports (2025)")
      end
    end
  end
end
