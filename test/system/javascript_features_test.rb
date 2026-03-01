require "test_helper"

class JavaScriptFeaturesTest < ActionDispatch::SystemTestCase
  include Warden::Test::Helpers
  driven_by(:cuprite)

  after do
    Warden.test_reset!
  end

  it "FullCalendar renders on calendar page" do
    company = create(:company)
    manager = create(:user, company: company, role: :manager)
    employee = create(:user, company: company, role: :employee, manager: manager)
    create(:time_off_request, user: employee, status: :approved,
           start_date: Date.current + 1.day, end_date: Date.current + 3.days)

    login_as manager
    visit calendar_index_path

    assert_selector ".fc"
    assert_selector ".fc-daygrid-day"
    assert_selector ".fc-header-toolbar"
  end

  it "flatpickr date range picker submits form" do
    company = create(:company)
    employee = create(:user, company: company, role: :employee)
    create(:leave_balance, user: employee, leave_type: :vacation, year: Date.current.year)

    login_as employee
    visit new_time_off_request_path

    start_date = (Date.current + 7.days).to_s
    end_date = (Date.current + 9.days).to_s
    execute_script(<<~JS, start_date, end_date)
      var startEl = document.getElementById('time_off_request_start_date');
      var endEl = document.getElementById('time_off_request_end_date');
      startEl.value = arguments[0];
      endEl.value = arguments[1];
      startEl.dispatchEvent(new Event('change', { bubbles: true }));
      endEl.dispatchEvent(new Event('change', { bubbles: true }));
    JS

    select "Vacation", from: "Leave type"
    fill_in "Reason", with: "Testing JS date picker"
    click_on "Submit Request"

    assert_text "Time off request was successfully created."
  end

  # With js_errors: true on the Cuprite driver, any JS error auto-raises
  # Ferrum::JavaScriptError. Visiting each page is sufficient to catch errors.
  it "no JS errors on key pages" do
    company = create(:company)
    manager = create(:user, company: company, role: :manager)
    employee = create(:user, company: company, role: :employee, manager: manager)
    create(:leave_balance, user: manager, leave_type: :vacation, year: Date.current.year)
    create(:time_off_request, user: employee, status: :pending,
           start_date: Date.current + 7.days, end_date: Date.current + 9.days)

    login_as manager

    visit root_path
    assert_text "Dashboard"

    visit calendar_index_path
    assert_selector ".fc"

    visit time_off_requests_path
    assert_text "All Time Off Requests"

    visit new_time_off_request_path
    assert_text "New Time Off Request"

    visit reports_path
    assert_text "Reports"
  end
end
