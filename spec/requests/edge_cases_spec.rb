require 'rails_helper'

RSpec.describe "Edge cases", type: :request do
  include ActiveJob::TestHelper

  let(:company) { create(:company) }
  let(:manager) { create(:user, role: :manager, company: company) }
  let(:employee) { create(:user, role: :employee, company: company, manager: manager) }

  describe "Unauthenticated access" do
    it "redirects to sign-in for dashboard" do
      get root_path
      expect(response).to redirect_to(new_user_session_path)
    end

    it "redirects to sign-in for time off requests index" do
      get time_off_requests_path
      expect(response).to redirect_to(new_user_session_path)
    end

    it "redirects to sign-in for creating a request" do
      post time_off_requests_path, params: { time_off_request: { start_date: Date.tomorrow, end_date: Date.tomorrow + 1.day, leave_type: "vacation" } }
      expect(response).to redirect_to(new_user_session_path)
    end

    it "redirects to sign-in for showing a request" do
      time_off_request = create(:time_off_request, user: employee)
      get time_off_request_path(time_off_request)
      expect(response).to redirect_to(new_user_session_path)
    end

    it "redirects to sign-in for approve action" do
      time_off_request = create(:time_off_request, user: employee, status: :pending)
      patch approve_time_off_request_path(time_off_request), params: { comment: "Ok" }
      expect(response).to redirect_to(new_user_session_path)
    end

    it "redirects to sign-in for deny action" do
      time_off_request = create(:time_off_request, user: employee, status: :pending)
      patch deny_time_off_request_path(time_off_request), params: { comment: "No" }
      expect(response).to redirect_to(new_user_session_path)
    end
  end

  describe "Balance overflow on approval" do
    before { sign_in manager }

    it "allows approval even when used_days would exceed total_days" do
      monday = Date.tomorrow
      monday += 1.day until monday.monday?
      friday = monday + 11.days

      create(:leave_balance, user: employee, leave_type: :vacation, year: monday.year, total_days: 15, used_days: 14)

      time_off_request = create(:time_off_request, user: employee, start_date: monday, end_date: friday, status: :pending, leave_type: :vacation)

      patch approve_time_off_request_path(time_off_request), params: { comment: "Approved" }
      expect(response).to redirect_to(time_off_request_path(time_off_request))

      balance = LeaveBalance.find_by(user: employee, leave_type: :vacation, year: monday.year)
      expected_days = BusinessDaysCalculator.call(monday, friday)
      expect(balance.used_days).to eq(14 + expected_days)
      expect(balance.used_days).to be > balance.total_days
    end
  end

  describe "Concurrent status transition protection" do
    before { sign_in manager }

    it "only creates one response when approved twice (policy + service lock guard)" do
      time_off_request = create(:time_off_request, user: employee, status: :pending)

      patch approve_time_off_request_path(time_off_request), params: { comment: "First approval" }
      expect(time_off_request.reload).to be_approved
      expect(time_off_request.request_responses.count).to eq(1)

      patch approve_time_off_request_path(time_off_request), params: { comment: "Second approval" }
      expect(response).to redirect_to(root_path)
      expect(time_off_request.request_responses.count).to eq(1)
    end

    it "prevents denying after approval (policy + service lock guard)" do
      time_off_request = create(:time_off_request, user: employee, status: :pending)

      patch approve_time_off_request_path(time_off_request), params: { comment: "Approved" }
      expect(time_off_request.reload).to be_approved

      patch deny_time_off_request_path(time_off_request), params: { comment: "Changed my mind" }
      expect(response).to redirect_to(root_path)
      expect(time_off_request.reload).to be_approved
    end

    it "prevents approving after denial (policy + service lock guard)" do
      time_off_request = create(:time_off_request, user: employee, status: :pending)

      patch deny_time_off_request_path(time_off_request), params: { comment: "Denied for now" }
      expect(time_off_request.reload).to be_denied

      patch approve_time_off_request_path(time_off_request), params: { comment: "Actually approved" }
      expect(response).to redirect_to(root_path)
      expect(time_off_request.reload).to be_denied
    end
  end

  describe "Balance deduction does not double-count on re-approval scenario" do
    before { sign_in manager }

    it "deducts balance once per approval" do
      monday = Date.tomorrow
      monday += 1.day until monday.monday?
      wednesday = monday + 2.days

      time_off_request = create(:time_off_request, user: employee, start_date: monday, end_date: wednesday, status: :pending, leave_type: :vacation)

      perform_enqueued_jobs do
        patch approve_time_off_request_path(time_off_request), params: { comment: "Go ahead" }
      end

      balance = LeaveBalance.find_by(user: employee, leave_type: :vacation, year: monday.year)
      expected_days = BusinessDaysCalculator.call(monday, wednesday)
      expect(balance.used_days).to eq(expected_days)

      patch approve_time_off_request_path(time_off_request), params: { comment: "Double approve" }
      expect(response).to redirect_to(root_path)
      expect(balance.reload.used_days).to eq(expected_days)
    end
  end
end
