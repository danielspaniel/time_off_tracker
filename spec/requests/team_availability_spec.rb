require 'rails_helper'

RSpec.describe "Team Availability", type: :request do
  before do
    @company = create(:company)
    @manager = create(:user, role: :manager, company: @company, first_name: "Mike", last_name: "Boss")
    @employee = create(:user, role: :employee, company: @company, manager: @manager, first_name: "Erin", last_name: "Worker")
    @coworker = create(:user, role: :employee, company: @company, manager: @manager, first_name: "Carl", last_name: "Colleague")
  end

  describe "GET /time_off_requests/team_availability" do
    context "as a manager" do
      before { sign_in @manager }

      it "returns teammates with overlapping time off" do
        start_date = Date.current.next_occurring(:monday)
        end_date = start_date + 4.days
        create(:time_off_request, user: @employee, status: :approved, start_date: start_date, end_date: end_date, leave_type: :vacation)

        get team_availability_time_off_requests_path(format: :json, start_date: start_date.to_s, end_date: end_date.to_s)
        expect(response).to have_http_status(:success)

        data = JSON.parse(response.body)
        expect(data.length).to eq(1)
        expect(data.first["name"]).to eq("Erin Worker")
        expect(data.first["leave_type"]).to eq("Vacation")
        expect(data.first["status"]).to eq("Approved")
      end

      it "excludes the current user's own requests" do
        start_date = Date.current.next_occurring(:monday)
        end_date = start_date + 2.days
        create(:time_off_request, user: @manager, status: :pending, start_date: start_date, end_date: end_date)

        get team_availability_time_off_requests_path(format: :json, start_date: start_date.to_s, end_date: end_date.to_s)
        data = JSON.parse(response.body)
        expect(data.length).to eq(0)
      end

      it "excludes denied requests" do
        start_date = Date.current.next_occurring(:monday)
        end_date = start_date + 2.days
        create(:time_off_request, user: @employee, status: :denied, start_date: start_date, end_date: end_date)

        get team_availability_time_off_requests_path(format: :json, start_date: start_date.to_s, end_date: end_date.to_s)
        data = JSON.parse(response.body)
        expect(data.length).to eq(0)
      end

      it "returns empty array with missing dates" do
        get team_availability_time_off_requests_path(format: :json)
        expect(response).to have_http_status(:success)
        expect(JSON.parse(response.body)).to eq([])
      end
    end

    context "as an employee" do
      before { sign_in @employee }

      it "only shows teammates visible via policy scope" do
        start_date = Date.current.next_occurring(:monday)
        end_date = start_date + 2.days
        create(:time_off_request, user: @coworker, status: :approved, start_date: start_date, end_date: end_date)

        get team_availability_time_off_requests_path(format: :json, start_date: start_date.to_s, end_date: end_date.to_s)
        data = JSON.parse(response.body)
        # Employees can only see their own requests, so coworker's request is not visible
        expect(data.length).to eq(0)
      end
    end

    context "cross-company isolation" do
      it "does not return requests from other companies" do
        other_company = create(:company)
        other_employee = create(:user, role: :employee, company: other_company)
        start_date = Date.current.next_occurring(:monday)
        end_date = start_date + 2.days
        create(:time_off_request, user: other_employee, status: :approved, start_date: start_date, end_date: end_date)

        sign_in @manager
        get team_availability_time_off_requests_path(format: :json, start_date: start_date.to_s, end_date: end_date.to_s)
        data = JSON.parse(response.body)
        expect(data.length).to eq(0)
      end
    end
  end
end
