require "test_helper"

class TimeOffRequestsSystemTest < ActionDispatch::SystemTestCase
  include Warden::Test::Helpers
  driven_by(:rack_test)

  before do
    @company = create(:company)
    @manager = create(:user, company: @company, role: :manager)
    @employee = create(:user, company: @company, role: :employee, manager: @manager)
    create(:leave_balance, user: @employee, leave_type: :vacation, year: Date.current.year)
    login_as @employee
  end

  after do
    Warden.test_reset!
  end

  describe "creating a time off request" do
    it "submits a valid request and shows success flash and content" do
      visit root_path
      click_on "New Request"

      select "Vacation", from: "Leave type"
      find("#time_off_request_start_date", visible: false).set((Date.current + 7.days).to_s)
      find("#time_off_request_end_date", visible: false).set((Date.current + 9.days).to_s)
      fill_in "Reason", with: "Family vacation to the beach"
      click_on "Submit Request"

      assert_text "Time off request was successfully created."
      assert_text "Family vacation to the beach"
      assert_text "Vacation"
    end

    it "shows validation errors for blank dates" do
      visit new_time_off_request_path

      fill_in "Reason", with: "No dates provided"
      click_on "Submit Request"

      assert_text "can't be blank"
    end

    it "shows validation error for past start date" do
      visit new_time_off_request_path

      find("#time_off_request_start_date", visible: false).set((Date.current - 5.days).to_s)
      find("#time_off_request_end_date", visible: false).set((Date.current - 3.days).to_s)
      fill_in "Reason", with: "Past dates test"
      click_on "Submit Request"

      assert_text "can't be in the past"
    end
  end

  describe "editing a time off request" do
    before do
      @request = create(:time_off_request,
        user: @employee,
        status: :pending,
        start_date: Date.current + 14.days,
        end_date: Date.current + 16.days,
        reason: "Original reason",
        leave_type: :vacation)
    end

    it "shows Edited and Resubmitted badges after reason change" do
      visit edit_time_off_request_path(@request)

      fill_in "Reason", with: "Updated reason for time off"
      find("#time_off_request_start_date", visible: false).set(@request.start_date.to_s)
      find("#time_off_request_end_date", visible: false).set(@request.end_date.to_s)
      click_on "Update Request"

      assert_text "Time off request was successfully updated."
      assert_text "Edited"
      assert_text "Resubmitted"
    end

    it "shows date changes in the timeline" do
      new_start = (Date.current + 21.days).to_s
      new_end = (Date.current + 23.days).to_s

      visit edit_time_off_request_path(@request)
      find("#time_off_request_start_date", visible: false).set(new_start)
      find("#time_off_request_end_date", visible: false).set(new_end)
      click_on "Update Request"

      assert_text "Time off request was successfully updated."
      assert_text "Start date"
      assert_text "changed from"
    end

    it "changes denied request back to pending with timeline badges" do
      @request.update_column(:status, TimeOffRequest.statuses[:denied])

      visit edit_time_off_request_path(@request)
      fill_in "Reason", with: "Please reconsider my request"
      find("#time_off_request_start_date", visible: false).set(@request.start_date.to_s)
      find("#time_off_request_end_date", visible: false).set(@request.end_date.to_s)
      click_on "Update Request"

      assert_text "Time off request was successfully updated."
      assert_text "Pending"
      assert_text "Edited"
      assert_text "Resubmitted"
    end
  end

  describe "cancelling a time off request" do
    it "soft deletes and shows success flash" do
      request = create(:time_off_request,
        user: @employee,
        status: :pending,
        start_date: Date.current + 7.days,
        end_date: Date.current + 9.days)

      visit time_off_request_path(request)
      click_on "Cancel Request"

      assert_text "Time off request was successfully cancelled."
    end
  end
end
