require "test_helper"

class CalendarTest < ActionDispatch::IntegrationTest
  before do
    @company = create(:company)
    @manager = create(:user, company: @company, role: :manager, first_name: "Mgr", last_name: "One")
    @employee = create(:user, company: @company, role: :employee, manager: @manager, first_name: "Emp", last_name: "One")
    @admin = create(:user, company: @company, role: :admin, first_name: "Adm", last_name: "One")

    @other_company = create(:company)
    @other_employee = create(:user, company: @other_company, role: :employee)
  end

  describe "GET /calendar" do
    it "renders calendar page" do
      sign_in @employee
      get calendar_index_path
      assert_response :success
    end

    it "redirects unauthenticated users" do
      get calendar_index_path
      assert_response :redirect
    end
  end

  describe "GET /calendar/events (JSON)" do
    before do
      @start_param = Date.tomorrow.iso8601
      @end_param = (Date.tomorrow + 30.days).iso8601
    end

    it "returns bad request for invalid dates" do
      sign_in @employee
      get events_calendar_index_path(start: "not-a-date", end: "bad")
      assert_response :bad_request
    end

    it "employee sees only own events" do
      my_req = create(:time_off_request, user: @employee,
                      start_date: Date.tomorrow + 1.day, end_date: Date.tomorrow + 3.days)
      other_req = create(:time_off_request, user: @manager,
                         start_date: Date.tomorrow + 1.day, end_date: Date.tomorrow + 3.days)
      sign_in @employee
      get events_calendar_index_path(start: @start_param, end: @end_param), as: :json
      assert_response :success
      events = JSON.parse(response.body)
      event_ids = events.select { |e| e["id"].is_a?(Integer) }.map { |e| e["id"] }
      assert_includes event_ids, my_req.id
      refute_includes event_ids, other_req.id
    end

    it "manager sees own and direct reports" do
      emp_req = create(:time_off_request, user: @employee,
                       start_date: Date.tomorrow + 1.day, end_date: Date.tomorrow + 3.days)
      mgr_req = create(:time_off_request, user: @manager,
                       start_date: Date.tomorrow + 1.day, end_date: Date.tomorrow + 3.days)
      sign_in @manager
      get events_calendar_index_path(start: @start_param, end: @end_param), as: :json
      assert_response :success
      events = JSON.parse(response.body)
      event_ids = events.select { |e| e["id"].is_a?(Integer) }.map { |e| e["id"] }
      assert_includes event_ids, emp_req.id
      assert_includes event_ids, mgr_req.id
    end

    it "admin sees all company events" do
      emp_req = create(:time_off_request, user: @employee,
                       start_date: Date.tomorrow + 1.day, end_date: Date.tomorrow + 3.days)
      mgr_req = create(:time_off_request, user: @manager,
                       start_date: Date.tomorrow + 1.day, end_date: Date.tomorrow + 3.days)
      sign_in @admin
      get events_calendar_index_path(start: @start_param, end: @end_param), as: :json
      assert_response :success
      events = JSON.parse(response.body)
      event_ids = events.select { |e| e["id"].is_a?(Integer) }.map { |e| e["id"] }
      assert_includes event_ids, emp_req.id
      assert_includes event_ids, mgr_req.id
    end

    it "filters by date range" do
      in_range = create(:time_off_request, user: @employee,
                        start_date: Date.tomorrow + 2.days, end_date: Date.tomorrow + 4.days)
      out_of_range = create(:time_off_request, user: @employee,
                            start_date: Date.tomorrow + 60.days, end_date: Date.tomorrow + 62.days)
      sign_in @employee
      get events_calendar_index_path(start: @start_param, end: @end_param), as: :json
      events = JSON.parse(response.body)
      event_ids = events.select { |e| e["id"].is_a?(Integer) }.map { |e| e["id"] }
      assert_includes event_ids, in_range.id
      refute_includes event_ids, out_of_range.id
    end

    it "excludes cancelled requests" do
      req = create(:time_off_request, user: @employee,
                   start_date: Date.tomorrow + 1.day, end_date: Date.tomorrow + 3.days)
      req.discard
      sign_in @employee
      get events_calendar_index_path(start: @start_param, end: @end_param), as: :json
      events = JSON.parse(response.body)
      event_ids = events.select { |e| e["id"].is_a?(Integer) }.map { |e| e["id"] }
      refute_includes event_ids, req.id
    end

    it "returns empty array when no events" do
      sign_in @employee
      get events_calendar_index_path(start: @start_param, end: @end_param), as: :json
      assert_response :success
      events = JSON.parse(response.body)
      assert_equal [], events
    end

    it "returns correct event structure" do
      req = create(:time_off_request, user: @employee,
                   start_date: Date.tomorrow + 1.day, end_date: Date.tomorrow + 3.days,
                   leave_type: :vacation)
      sign_in @employee
      get events_calendar_index_path(start: @start_param, end: @end_param), as: :json
      events = JSON.parse(response.body)
      event = events.find { |e| e["id"] == req.id }
      assert event, "Expected event for request"
      assert_equal req.id, event["id"]
      assert_includes event["title"], @employee.full_name
      assert_includes event["title"], "Vacation"
      assert event["start"].present?
      assert event["end"].present?
      assert event["url"].present?
      assert event["color"].present?
    end
  end
end
