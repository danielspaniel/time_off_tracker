require 'rails_helper'

RSpec.describe "Dashboards", type: :request do
  before do
    @company = create(:company)
    @manager = create(:user, role: :manager, company: @company, first_name: "Mike", last_name: "Boss")
    @admin = create(:user, role: :admin, company: @company, first_name: "Ada", last_name: "Admin")
    @employee = create(:user, role: :employee, company: @company, manager: @manager, first_name: "Jim", last_name: "Worker")
  end

  describe "GET /" do
    it "shows the employee's own requests on the dashboard" do
      sign_in @employee
      create(:time_off_request, user: @employee, leave_type: :sick)
      get root_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include("My Recent Requests")
      expect(response.body).to include("Sick")
      expect(response.body).not_to include("Pending Approvals")
    end

    it "shows the Pending Approvals section for a manager with direct report requests" do
      sign_in @manager
      create(:time_off_request, user: @employee, status: :pending)
      get root_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Pending Approvals")
      expect(response.body).to include(@employee.full_name)
    end

    it "shows the Pending Approvals section for an admin with all company requests" do
      sign_in @admin
      create(:time_off_request, user: @employee, status: :pending)
      get root_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Pending Approvals")
      expect(response.body).to include(@employee.full_name)
    end
  end
end
