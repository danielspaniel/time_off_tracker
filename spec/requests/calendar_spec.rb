require 'rails_helper'

RSpec.describe "Calendar", type: :request do
  before do
    @company = create(:company)
    @other_company = create(:company)
    @manager = create(:user, role: :manager, company: @company, first_name: "Mike", last_name: "Boss")
    @admin = create(:user, role: :admin, company: @company, first_name: "Ada", last_name: "Admin")
    @employee = create(:user, role: :employee, company: @company, manager: @manager, first_name: "Jim", last_name: "Worker")
    @other_employee = create(:user, role: :employee, company: @other_company, first_name: "Other", last_name: "Person")
  end

  describe "GET /calendar" do
    it "renders the calendar page for an employee" do
      sign_in @employee
      get calendar_index_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Team Calendar")
      expect(response.body).to include("calendar")
    end

    it "redirects unauthenticated users to sign in" do
      get calendar_index_path
      expect(response).to redirect_to(new_user_session_path)
    end
  end

  describe "GET /calendar/events.json" do
    it "returns bad_request for invalid date parameters" do
      sign_in @employee

      get events_calendar_index_path(format: :json, start: "not-a-date", end: "2026-03-01")

      expect(response).to have_http_status(:bad_request)
      expect(JSON.parse(response.body)["error"]).to include("Invalid date range")
    end

    context "as an employee" do
      before { sign_in @employee }

      it "returns only the employee's own requests" do
        own_request = create(:time_off_request, user: @employee, leave_type: :vacation,
                              start_date: Date.today + 5, end_date: Date.today + 10)
        create(:time_off_request, user: @manager, leave_type: :sick,
                start_date: Date.today + 5, end_date: Date.today + 7)

        get events_calendar_index_path(format: :json, start: Date.today.to_s, end: (Date.today + 30).to_s)

        events = JSON.parse(response.body)
        expect(events.length).to eq(1)
        expect(events.first["title"]).to include(@employee.full_name)
        expect(events.first["title"]).to include("Vacation")
        expect(events.first["id"]).to eq(own_request.id)
      end
    end

    context "as a manager" do
      before { sign_in @manager }

      it "returns the manager's own requests and their direct reports' requests" do
        create(:time_off_request, user: @manager, leave_type: :personal,
                start_date: Date.today + 1, end_date: Date.today + 3)
        create(:time_off_request, user: @employee, leave_type: :vacation,
                start_date: Date.today + 5, end_date: Date.today + 10)
        create(:time_off_request, user: @other_employee, leave_type: :sick,
                start_date: Date.today + 5, end_date: Date.today + 7)

        get events_calendar_index_path(format: :json, start: Date.today.to_s, end: (Date.today + 30).to_s)

        events = JSON.parse(response.body)
        expect(events.length).to eq(2)
        names = events.map { |e| e["title"] }
        expect(names).to include(a_string_including(@manager.full_name))
        expect(names).to include(a_string_including(@employee.full_name))
        expect(names).not_to include(a_string_including(@other_employee.full_name))
      end
    end

    context "as an admin" do
      before { sign_in @admin }

      it "returns all requests in the company" do
        create(:time_off_request, user: @employee, leave_type: :vacation,
                start_date: Date.today + 1, end_date: Date.today + 5)
        create(:time_off_request, user: @manager, leave_type: :sick,
                start_date: Date.today + 2, end_date: Date.today + 4)
        create(:time_off_request, user: @other_employee, leave_type: :personal,
                start_date: Date.today + 3, end_date: Date.today + 6)

        get events_calendar_index_path(format: :json, start: Date.today.to_s, end: (Date.today + 30).to_s)

        events = JSON.parse(response.body)
        expect(events.length).to eq(2)
        names = events.map { |e| e["title"] }
        expect(names).to include(a_string_including(@employee.full_name))
        expect(names).to include(a_string_including(@manager.full_name))
        expect(names).not_to include(a_string_including(@other_employee.full_name))
      end
    end

    it "filters events by date range" do
      sign_in @employee
      create(:time_off_request, user: @employee, leave_type: :vacation,
              start_date: Date.today + 5, end_date: Date.today + 10)
      create(:time_off_request, user: @employee, leave_type: :sick,
              start_date: Date.today + 60, end_date: Date.today + 65)

      get events_calendar_index_path(format: :json, start: Date.today.to_s, end: (Date.today + 30).to_s)

      events = JSON.parse(response.body)
      expect(events.length).to eq(1)
      expect(events.first["title"]).to include("Vacation")
    end

    it "excludes cancelled requests" do
      sign_in @employee
      kept = create(:time_off_request, user: @employee, leave_type: :vacation,
                     start_date: Date.today + 5, end_date: Date.today + 10)
      cancelled = create(:time_off_request, user: @employee, leave_type: :sick,
                          start_date: Date.today + 15, end_date: Date.today + 17)
      cancelled.discard

      get events_calendar_index_path(format: :json, start: Date.today.to_s, end: (Date.today + 30).to_s)

      events = JSON.parse(response.body)
      expect(events.length).to eq(1)
      expect(events.first["id"]).to eq(kept.id)
    end

    it "returns an empty array when no events exist in the date range" do
      sign_in @employee

      get events_calendar_index_path(format: :json, start: Date.today.to_s, end: (Date.today + 30).to_s)

      events = JSON.parse(response.body)
      expect(events).to eq([])
    end

    it "returns correct event structure" do
      sign_in @employee
      request = create(:time_off_request, user: @employee, leave_type: :vacation, status: :approved,
                        start_date: Date.today + 5, end_date: Date.today + 10)

      get events_calendar_index_path(format: :json, start: Date.today.to_s, end: (Date.today + 30).to_s)

      event = JSON.parse(response.body).first
      expect(event["id"]).to eq(request.id)
      expect(event["title"]).to eq("\u2713 #{@employee.full_name} - Vacation")
      expect(event["start"]).to eq((Date.today + 5).to_s)
      expect(event["end"]).to eq((Date.today + 11).to_s)
      expect(event["url"]).to eq(time_off_request_path(request))
      expect(event["color"]).to eq("#0d6efd")
      expect(event["classNames"]).to eq(["event-approved"])
    end
  end
end
