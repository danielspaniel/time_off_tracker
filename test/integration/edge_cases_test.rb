require "test_helper"

class EdgeCasesTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  before do
    @company = create(:company)
    @manager = create(:user, company: @company, role: :manager, first_name: "Mgr", last_name: "Edge")
    @employee = create(:user, company: @company, role: :employee, manager: @manager, first_name: "Emp", last_name: "Edge")
    @admin = create(:user, company: @company, role: :admin, first_name: "Adm", last_name: "Edge")
  end

  describe "unauthenticated access" do
    it "redirects root to sign-in" do
      get root_path
      assert_response :redirect
    end

    it "redirects index to sign-in" do
      get time_off_requests_path
      assert_response :redirect
    end

    it "redirects create to sign-in" do
      post time_off_requests_path, params: {
        time_off_request: { start_date: Date.tomorrow, end_date: Date.tomorrow + 1.day, leave_type: "vacation" }
      }
      assert_response :redirect
    end

    it "redirects show to sign-in" do
      time_off_request = create(:time_off_request, user: @employee)
      get time_off_request_path(time_off_request)
      assert_response :redirect
    end

    it "redirects approve to sign-in" do
      time_off_request = create(:time_off_request, user: @employee)
      patch approve_time_off_request_path(time_off_request)
      assert_response :redirect
    end

    it "redirects deny to sign-in" do
      time_off_request = create(:time_off_request, user: @employee)
      patch deny_time_off_request_path(time_off_request), params: { comment: "No" }
      assert_response :redirect
    end
  end

  describe "balance overflow" do
    it "approval works even when used_days exceeds total_days" do
      balance = create(:leave_balance, user: @employee, leave_type: :vacation,
                       year: Date.tomorrow.year, total_days: 5, used_days: 5)
      time_off_request = create(:time_off_request, user: @employee, leave_type: :vacation)
      sign_in @manager
      perform_enqueued_jobs do
        patch approve_time_off_request_path(time_off_request)
      end
      assert_equal "approved", time_off_request.reload.status
      assert balance.reload.used_days > balance.total_days
    end
  end

  describe "concurrent status protection" do
    before do
      @tor = create(:time_off_request, user: @employee)
    end

    it "double approve is blocked" do
      sign_in @manager
      perform_enqueued_jobs do
        patch approve_time_off_request_path(@tor)
      end
      assert_equal "approved", @tor.reload.status

      assert_no_difference "RequestResponse.count" do
        patch approve_time_off_request_path(@tor)
      end
    end

    it "deny after approve is blocked" do
      sign_in @manager
      perform_enqueued_jobs do
        patch approve_time_off_request_path(@tor)
      end
      assert_equal "approved", @tor.reload.status

      patch deny_time_off_request_path(@tor), params: { comment: "Changed mind" }
      assert_redirected_to root_path
      assert_equal "approved", @tor.reload.status
    end

    it "approve after deny is blocked" do
      sign_in @manager
      perform_enqueued_jobs do
        patch deny_time_off_request_path(@tor), params: { comment: "No" }
      end
      assert_equal "denied", @tor.reload.status

      patch approve_time_off_request_path(@tor)
      assert_redirected_to root_path
      assert_equal "denied", @tor.reload.status
    end
  end

  describe "no double balance deduction on re-approval attempt" do
    it "does not deduct again when already approved" do
      balance = create(:leave_balance, user: @employee, leave_type: :vacation,
                       year: Date.tomorrow.year, total_days: 15, used_days: 0)
      time_off_request = create(:time_off_request, user: @employee, leave_type: :vacation)
      sign_in @manager
      perform_enqueued_jobs do
        patch approve_time_off_request_path(time_off_request)
      end
      used_after_first = balance.reload.used_days

      patch approve_time_off_request_path(time_off_request)
      assert_equal used_after_first, balance.reload.used_days
    end
  end
end
