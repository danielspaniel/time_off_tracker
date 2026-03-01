require "test_helper"

class CompanyDatesTest < ActionDispatch::IntegrationTest
  before do
    @company = create(:company)
    @admin = create(:user, company: @company, role: :admin, first_name: "Adm", last_name: "Dates")
    @manager = create(:user, company: @company, role: :manager, first_name: "Mgr", last_name: "Dates")
    @employee = create(:user, company: @company, role: :employee, manager: @manager, first_name: "Emp", last_name: "Dates")
  end

  describe "admin CRUD" do
    it "lists holidays and blackouts" do
      create(:company_date, :holiday, company: @company, name: "Christmas", date: Date.new(Date.current.year, 12, 25))
      create(:company_date, :blackout, company: @company, name: "Year End Freeze", date: Date.new(Date.current.year, 12, 31))
      sign_in @admin
      get company_dates_path
      assert_response :success
      assert_includes response.body, "Christmas"
      assert_includes response.body, "Year End Freeze"
    end

    it "creates a holiday" do
      sign_in @admin
      assert_difference "CompanyDate.count", 1 do
        post company_dates_path, params: {
          company_date: { date: Date.tomorrow + 60.days, name: "New Holiday", date_type: "holiday" }
        }
      end
      assert_redirected_to company_dates_path
    end

    it "creates a blackout" do
      sign_in @admin
      assert_difference "CompanyDate.count", 1 do
        post company_dates_path, params: {
          company_date: { date: Date.tomorrow + 70.days, name: "Code Freeze", date_type: "blackout" }
        }
      end
      assert_redirected_to company_dates_path
    end

    it "rejects invalid company date" do
      sign_in @admin
      assert_no_difference "CompanyDate.count" do
        post company_dates_path, params: {
          company_date: { date: "", name: "", date_type: "holiday" }
        }
      end
      assert_response :unprocessable_content
    end

    it "updates a company date" do
      cd = create(:company_date, :holiday, company: @company, name: "Old Name")
      sign_in @admin
      patch company_date_path(cd), params: { company_date: { name: "Updated Name" } }
      assert_redirected_to company_dates_path
      assert_equal "Updated Name", cd.reload.name
    end

    it "deletes a company date" do
      cd = create(:company_date, :holiday, company: @company)
      sign_in @admin
      assert_difference "CompanyDate.count", -1 do
        delete company_date_path(cd)
      end
      assert_redirected_to company_dates_path
    end
  end

  describe "manager access" do
    it "redirects unauthorized" do
      sign_in @manager
      get company_dates_path
      assert_redirected_to root_path
    end
  end

  describe "employee access" do
    it "redirects unauthorized" do
      sign_in @employee
      get company_dates_path
      assert_redirected_to root_path
    end
  end

  describe "calendar integration" do
    it "includes company dates as background events in calendar JSON" do
      holiday = create(:company_date, :holiday, company: @company,
                       name: "Memorial Day", date: Date.tomorrow + 5.days)
      sign_in @admin
      get events_calendar_index_path(
        start: Date.tomorrow.iso8601,
        end: (Date.tomorrow + 30.days).iso8601
      ), as: :json
      assert_response :success
      events = JSON.parse(response.body)
      bg_event = events.find { |e| e["id"] == "cd-#{holiday.id}" }
      assert bg_event, "Expected company date as background event"
      assert_equal "background", bg_event["display"]
      assert_equal "Memorial Day", bg_event["title"]
    end
  end
end
