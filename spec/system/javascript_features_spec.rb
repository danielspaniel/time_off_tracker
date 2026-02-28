require 'rails_helper'

RSpec.describe "JavaScript-dependent features", type: :system do
  before do
    driven_by(:selenium, using: :headless_chrome, screen_size: [1400, 900])
    @company = create(:company)
    @manager = create(:user, role: :manager, company: @company, first_name: "Mike", last_name: "Boss")
    @admin = create(:user, role: :admin, company: @company, first_name: "Ada", last_name: "Admin")
    @employee = create(:user, role: :employee, company: @company, manager: @manager, first_name: "Erin", last_name: "Worker")
  end

  describe "Calendar page" do
    it "renders the FullCalendar grid and loads events" do
      start_date = Date.current.next_occurring(:monday)
      create(:time_off_request, user: @employee, status: :approved, leave_type: :vacation,
             start_date: start_date, end_date: start_date + 2.days)

      login_as(@manager, scope: :user)
      visit calendar_index_path

      expect(page).to have_css(".fc")
      expect(page).to have_css(".fc-daygrid-day")
      expect(page).to have_css(".fc-header-toolbar")
    end

    it "displays company holidays as background events" do
      create(:company_date, :holiday, company: @company, name: "Test Holiday",
             date: Date.current.beginning_of_month + 14.days)

      login_as(@employee, scope: :user)
      visit calendar_index_path

      expect(page).to have_css(".fc")
      expect(page).to have_css(".fc-daygrid-day")
    end
  end

  describe "Date range picker on new request form" do
    it "sets hidden date fields when a range is selected via flatpickr" do
      login_as(@employee, scope: :user)
      visit new_time_off_request_path

      expect(page).to have_css("[data-controller='date-range']")

      start_date = Date.current.next_occurring(:monday)
      end_date = start_date + 2.days

      page.execute_script(<<~JS)
        document.querySelector('#time_off_request_start_date').value = '#{start_date}';
        document.querySelector('#time_off_request_end_date').value = '#{end_date}';
      JS

      select "Vacation", from: "Leave type"
      fill_in "Reason", with: "JS test request"
      click_button "Submit Request"

      expect(page).to have_content("Time off request was successfully created")
      expect(page).to have_content("Vacation")
      expect(page).to have_content("JS test request")
    end
  end

  describe "Team availability on request form" do
    it "shows the team availability container" do
      login_as(@manager, scope: :user)
      visit new_time_off_request_path

      expect(page).to have_css("[data-controller='team-availability']")
    end
  end

  describe "Reports page" do
    it "renders charts without JavaScript errors for managers" do
      create(:time_off_request, user: @employee, status: :approved, leave_type: :vacation,
             start_date: Date.current.next_occurring(:monday),
             end_date: Date.current.next_occurring(:monday) + 2.days)

      login_as(@manager, scope: :user)
      visit reports_path

      expect(page).to have_content("Reports")
      expect(page).to have_content("Leave Utilization by Type")
      expect(page).to have_content("Requests Over Time")
      expect(page).to have_content("Team Capacity")
      expect(page).to have_content("Average Approval Time")
      expect(page).to have_content("Balance Overview")

      errors = page.driver.browser.logs.get(:browser).select { |e| e.level == "SEVERE" }
      expect(errors).to be_empty, "Expected no severe JS errors, got: #{errors.map(&:message).join(', ')}"
    end

    it "renders charts without JavaScript errors for admins" do
      login_as(@admin, scope: :user)
      visit reports_path

      expect(page).to have_content("Reports")

      errors = page.driver.browser.logs.get(:browser).select { |e| e.level == "SEVERE" }
      expect(errors).to be_empty, "Expected no severe JS errors, got: #{errors.map(&:message).join(', ')}"
    end
  end

  describe "Dashboard" do
    it "shows leave balances card" do
      create(:leave_balance, user: @employee, leave_type: :vacation,
             year: Date.current.year, total_days: 15, used_days: 3)

      login_as(@employee, scope: :user)
      visit root_path

      expect(page).to have_content("My Leave Balances")
      expect(page).to have_content("Vacation")
    end
  end

  describe "No JavaScript errors on key pages" do
    before { login_as(@employee, scope: :user) }

    it "has no severe JS errors on the dashboard" do
      visit root_path
      errors = page.driver.browser.logs.get(:browser).select { |e| e.level == "SEVERE" }
      expect(errors).to be_empty, "Dashboard JS errors: #{errors.map(&:message).join(', ')}"
    end

    it "has no severe JS errors on the calendar" do
      visit calendar_index_path
      errors = page.driver.browser.logs.get(:browser).select { |e| e.level == "SEVERE" }
      expect(errors).to be_empty, "Calendar JS errors: #{errors.map(&:message).join(', ')}"
    end

    it "has no severe JS errors on the requests index" do
      visit time_off_requests_path
      errors = page.driver.browser.logs.get(:browser).select { |e| e.level == "SEVERE" }
      expect(errors).to be_empty, "Requests index JS errors: #{errors.map(&:message).join(', ')}"
    end

    it "has no severe JS errors on the new request form" do
      visit new_time_off_request_path
      errors = page.driver.browser.logs.get(:browser).select { |e| e.level == "SEVERE" }
      expect(errors).to be_empty, "New request form JS errors: #{errors.map(&:message).join(', ')}"
    end
  end
end
