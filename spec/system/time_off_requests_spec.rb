require 'rails_helper'

RSpec.describe "TimeOffRequests", type: :system do
  before do
    driven_by(:rack_test)
    @company = create(:company)
    @manager = create(:user, role: :manager, company: @company)
    @employee = create(:user, role: :employee, company: @company, manager: @manager)
    login_as(@employee, scope: :user)
  end

  describe "Creating a request" do
    it "allows an employee to submit a valid request and see it on the show page" do
      visit root_path
      click_link "New Request"

      expect(page).to have_content("New Time Off Request")

      select "Vacation", from: "Leave type"
      find("#time_off_request_start_date", visible: false).set(Date.tomorrow.to_s)
      find("#time_off_request_end_date", visible: false).set((Date.tomorrow + 3.days).to_s)
      fill_in "Reason", with: "Family trip"
      click_button "Submit Request"

      expect(page).to have_content("Time off request was successfully created")
      expect(page).to have_content("Family trip")
      expect(page).to have_content("Vacation")
      expect(page).to have_content("Pending")
    end

    it "shows validation errors when submitting invalid data" do
      visit new_time_off_request_path
      click_button "Submit Request"

      expect(page).to have_content("prohibited this request from being saved")
      expect(page).to have_content("Start date can't be blank")
      expect(page).to have_content("End date can't be blank")

      find("#time_off_request_start_date", visible: false).set(2.days.ago.to_date.to_s)
      find("#time_off_request_end_date", visible: false).set(Date.tomorrow.to_s)
      click_button "Submit Request"

      expect(page).to have_content("Start date can't be in the past")
    end
  end

  describe "Editing a request" do
    before do
      @pending_request = create(:time_off_request, user: @employee, reason: "Original reason", status: :pending)
      @denied_request = create(:time_off_request, user: @employee, reason: "Denied reason", status: :denied,
                                start_date: Date.tomorrow + 10.days, end_date: Date.tomorrow + 12.days)
    end

    it "shows the reason change in the timeline with Edited & Resubmitted badges" do
      visit time_off_request_path(@pending_request)
      click_link "Edit Request"

      fill_in "Reason", with: "Updated reason"
      click_button "Update Request"

      expect(page).to have_content("Time off request was successfully updated")
      expect(page).to have_content("Updated reason")
      expect(page).to have_content("Edited")
      expect(page).to have_content("Resubmitted")
      expect(page).to have_content("Resubmitted for review to Manager: #{@manager.full_name}")
      expect(page).to have_content("Reason changed from Original reason to Updated reason")
      expect(page).not_to have_content("Start date changed from")
    end

    it "shows date changes in the timeline with Edited & Resubmitted badges" do
      visit time_off_request_path(@pending_request)
      click_link "Edit Request"

      find("#time_off_request_start_date", visible: false).set((Date.tomorrow + 5.days).to_s)
      find("#time_off_request_end_date", visible: false).set((Date.tomorrow + 7.days).to_s)
      click_button "Update Request"

      expect(page).to have_content("Time off request was successfully updated")
      expect(page).to have_content("Edited")
      expect(page).to have_content("Resubmitted")
      expect(page).to have_content("Start date changed from")
      expect(page).to have_content("End date changed from")
      expect(page).not_to have_content("Reason changed from")
    end

    it "shows a denied request becoming pending with timeline badges" do
      visit time_off_request_path(@denied_request)
      click_link "Edit Request"

      fill_in "Reason", with: "Fixed reason"
      click_button "Update Request"

      expect(page).to have_content("Time off request was successfully updated")
      expect(page).to have_content("Fixed reason")
      expect(page).to have_content("Pending")
      expect(page).to have_content("Edited")
      expect(page).to have_content("Resubmitted")
      expect(page).to have_content("Resubmitted for review to Manager: #{@manager.full_name}")
    end
  end

  describe "Cancelling a request" do
    it "shows a success flash after soft-deleting" do
      pending_request = create(:time_off_request, user: @employee, reason: "Mistake request", status: :pending)
      visit time_off_request_path(pending_request)
      click_button "Cancel Request"

      expect(page).to have_content("Time off request was successfully cancelled")
    end
  end
end
