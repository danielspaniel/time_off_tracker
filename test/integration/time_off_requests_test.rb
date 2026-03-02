require "test_helper"

class TimeOffRequestsTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  before do
    @company = create(:company)
    @manager = create(:user, company: @company, role: :manager, first_name: "Manager", last_name: "Boss")
    @employee = create(:user, company: @company, role: :employee, manager: @manager, first_name: "Employee", last_name: "Worker")
    @admin = create(:user, company: @company, role: :admin, first_name: "Admin", last_name: "User")

    @other_company = create(:company)
    @other_employee = create(:user, company: @other_company, role: :employee)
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

  describe "GET /time_off_requests (index)" do
    before do
      @request1 = create(:time_off_request, user: @employee, reason: "Beach vacation")
    end

    it "returns success and shows request content" do
      sign_in @employee
      get time_off_requests_path
      assert_response :success
      assert_includes response.body, @employee.full_name
    end

    it "hides cancelled requests by default" do
      cancelled = create(:time_off_request, user: @employee, reason: "Cancelled trip",
                         start_date: Date.tomorrow + 10.days, end_date: Date.tomorrow + 12.days)
      cancelled.discard
      sign_in @employee
      get time_off_requests_path
      assert_response :success
      refute_includes response.body, "Cancelled trip"
    end

    it "shows cancelled requests when include_cancelled=true" do
      cancelled = create(:time_off_request, user: @employee, reason: "Cancelled trip",
                         start_date: Date.tomorrow + 10.days, end_date: Date.tomorrow + 12.days)
      cancelled.discard
      sign_in @employee
      get time_off_requests_path(include_cancelled: "true")
      assert_response :success
      assert_includes response.body, @employee.full_name
    end

    it "manager sees team view by default" do
      sign_in @manager
      get time_off_requests_path
      assert_response :success
      assert_includes response.body, @employee.full_name
    end

    it "admin sees all company requests" do
      sign_in @admin
      get time_off_requests_path
      assert_response :success
      assert_includes response.body, @employee.full_name
    end

    it "supports owner filter param" do
      manager_request = create(:time_off_request, user: @manager, reason: "Manager vacation")
      sign_in @manager
      get time_off_requests_path(owner: "mine")
      assert_response :success
      assert_includes response.body, @manager.full_name
    end
  end

  describe "GET /time_off_requests/:id (show)" do
    it "displays request details" do
      time_off_request = create(:time_off_request, user: @employee, reason: "Family event")
      sign_in @employee
      get time_off_request_path(time_off_request)
      assert_response :success
      assert_includes response.body, "Family event"
      assert_includes response.body, @employee.full_name
    end
  end

  describe "POST /time_off_requests (create)" do
    it "creates with valid params and redirects" do
      sign_in @employee
      assert_difference "TimeOffRequest.count", 1 do
        perform_enqueued_jobs do
          post time_off_requests_path, params: {
            time_off_request: {
              start_date: Date.tomorrow,
              end_date: Date.tomorrow + 2.days,
              leave_type: "vacation",
              reason: "Holiday trip"
            }
          }
        end
      end
      assert_redirected_to time_off_request_path(TimeOffRequest.last)
    end

    it "rejects invalid params" do
      sign_in @employee
      assert_no_difference "TimeOffRequest.count" do
        post time_off_requests_path, params: {
          time_off_request: {
            start_date: "",
            end_date: "",
            leave_type: "vacation"
          }
        }
      end
      assert_response :unprocessable_content
    end
  end

  describe "GET /time_off_requests/:id/edit" do
    it "displays edit form for pending request" do
      time_off_request = create(:time_off_request, user: @employee)
      sign_in @employee
      get edit_time_off_request_path(time_off_request)
      assert_response :success
    end
  end

  describe "PATCH /time_off_requests/:id (update)" do
    it "updates a pending request and sends email" do
      time_off_request = create(:time_off_request, user: @employee)
      sign_in @employee
      perform_enqueued_jobs do
        patch time_off_request_path(time_off_request), params: {
          time_off_request: { reason: "Updated reason" }
        }
      end
      assert_redirected_to time_off_request_path(time_off_request)
      assert_equal "Updated reason", time_off_request.reload.reason
    end

    it "creates a PaperTrail version on update" do
      time_off_request = create(:time_off_request, user: @employee)
      sign_in @employee
      assert_difference "time_off_request.versions.count", 1 do
        patch time_off_request_path(time_off_request), params: {
          time_off_request: { reason: "Changed reason" }
        }
      end
    end

    it "resubmits a denied request back to pending" do
      time_off_request = create(:time_off_request, user: @employee, status: :denied)
      sign_in @employee
      perform_enqueued_jobs do
        patch time_off_request_path(time_off_request), params: {
          time_off_request: {
            start_date: Date.tomorrow + 5.days,
            end_date: Date.tomorrow + 7.days,
            reason: "Resubmitted"
          }
        }
      end
      assert_redirected_to time_off_request_path(time_off_request)
      assert_equal "pending", time_off_request.reload.status
    end

    it "rejects invalid update" do
      time_off_request = create(:time_off_request, user: @employee)
      sign_in @employee
      patch time_off_request_path(time_off_request), params: {
        time_off_request: { start_date: "", end_date: "" }
      }
      assert_response :unprocessable_content
    end

    it "handles overlapping denied resubmits" do
      existing = create(:time_off_request, user: @employee, status: :pending,
                        start_date: Date.tomorrow, end_date: Date.tomorrow + 2.days)
      denied = create(:time_off_request, user: @employee, status: :denied,
                      start_date: Date.tomorrow + 10.days, end_date: Date.tomorrow + 12.days)
      sign_in @employee
      patch time_off_request_path(denied), params: {
        time_off_request: {
          start_date: Date.tomorrow,
          end_date: Date.tomorrow + 2.days
        }
      }
      assert_response :unprocessable_content
    end
  end

  describe "DELETE /time_off_requests/:id (destroy)" do
    it "soft deletes a pending request" do
      time_off_request = create(:time_off_request, user: @employee)
      sign_in @employee
      delete time_off_request_path(time_off_request)
      assert_redirected_to time_off_requests_url
      assert time_off_request.reload.discarded?
    end
  end

  describe "authorization" do
    it "redirects cross-company user" do
      time_off_request = create(:time_off_request, user: @employee)
      sign_in @other_employee
      get time_off_request_path(time_off_request)
      assert_redirected_to root_path
    end

    it "prevents employee from editing another employee's request" do
      other = create(:user, company: @company, role: :employee, manager: @manager)
      time_off_request = create(:time_off_request, user: other)
      sign_in @employee
      get edit_time_off_request_path(time_off_request)
      assert_redirected_to root_path
    end

    it "prevents employee from approving" do
      time_off_request = create(:time_off_request, user: @employee)
      other_emp = create(:user, company: @company, role: :employee, manager: @manager)
      sign_in other_emp
      patch approve_time_off_request_path(time_off_request)
      assert_redirected_to root_path
    end

    it "prevents employee from denying" do
      time_off_request = create(:time_off_request, user: @employee)
      other_emp = create(:user, company: @company, role: :employee, manager: @manager)
      sign_in other_emp
      patch deny_time_off_request_path(time_off_request), params: { comment: "No" }
      assert_redirected_to root_path
    end

    it "prevents editing an approved request" do
      time_off_request = create(:time_off_request, user: @employee, status: :approved)
      sign_in @employee
      get edit_time_off_request_path(time_off_request)
      assert_redirected_to root_path
    end

    it "prevents cancelling an approved request" do
      time_off_request = create(:time_off_request, user: @employee, status: :approved)
      sign_in @employee
      delete time_off_request_path(time_off_request)
      assert_redirected_to root_path
      refute time_off_request.reload.discarded?
    end

    it "prevents cancelling a denied request" do
      time_off_request = create(:time_off_request, user: @employee, status: :denied)
      sign_in @employee
      delete time_off_request_path(time_off_request)
      assert_redirected_to root_path
      refute time_off_request.reload.discarded?
    end
  end

  describe "manager actions" do
    before do
      @pending_request = create(:time_off_request, user: @employee)
    end

    it "approve creates a response record" do
      sign_in @manager
      assert_difference "RequestResponse.count", 1 do
        perform_enqueued_jobs do
          patch approve_time_off_request_path(@pending_request)
        end
      end
      assert_equal "approved", @pending_request.reload.status
      assert_redirected_to time_off_request_path(@pending_request)
    end

    it "deny creates a response record" do
      sign_in @manager
      assert_difference "RequestResponse.count", 1 do
        perform_enqueued_jobs do
          patch deny_time_off_request_path(@pending_request), params: { comment: "Not this time" }
        end
      end
      assert_equal "denied", @pending_request.reload.status
    end

    it "deny without comment fails" do
      sign_in @manager
      assert_no_difference "RequestResponse.count" do
        patch deny_time_off_request_path(@pending_request), params: { comment: "" }
      end
      assert_equal "pending", @pending_request.reload.status
    end

    it "approve without comment works (uses default)" do
      sign_in @manager
      perform_enqueued_jobs do
        patch approve_time_off_request_path(@pending_request)
      end
      assert_equal "approved", @pending_request.reload.status
      assert_equal "Approved", @pending_request.request_responses.last.comment
    end

    it "double approve is blocked (second returns could not)" do
      sign_in @manager
      perform_enqueued_jobs do
        patch approve_time_off_request_path(@pending_request)
      end
      assert_equal "approved", @pending_request.reload.status
      patch approve_time_off_request_path(@pending_request)
      assert_redirected_to time_off_request_path(@pending_request)
    end

    it "double deny is blocked" do
      sign_in @manager
      perform_enqueued_jobs do
        patch deny_time_off_request_path(@pending_request), params: { comment: "No" }
      end
      assert_equal "denied", @pending_request.reload.status
      patch deny_time_off_request_path(@pending_request), params: { comment: "No again" }
      assert_redirected_to time_off_request_path(@pending_request)
    end

    it "deny after approve is blocked" do
      sign_in @manager
      perform_enqueued_jobs do
        patch approve_time_off_request_path(@pending_request)
      end
      assert_equal "approved", @pending_request.reload.status
      patch deny_time_off_request_path(@pending_request), params: { comment: "Changed mind" }
      assert_redirected_to time_off_request_path(@pending_request)
      assert_equal "approved", @pending_request.reload.status
    end

    it "approve after deny is blocked" do
      sign_in @manager
      perform_enqueued_jobs do
        patch deny_time_off_request_path(@pending_request), params: { comment: "Denied" }
      end
      patch approve_time_off_request_path(@pending_request)
      assert_redirected_to time_off_request_path(@pending_request)
    end

    it "manager who is not the owner's manager cannot approve" do
      other_manager = create(:user, company: @company, role: :manager)
      sign_in other_manager
      patch approve_time_off_request_path(@pending_request)
      assert_redirected_to root_path
    end

    it "manager cannot approve a cancelled request" do
      @pending_request.discard
      sign_in @manager
      patch approve_time_off_request_path(@pending_request)
      assert_redirected_to time_off_request_path(@pending_request)
      assert_equal "pending", @pending_request.reload.status
      assert_equal "This request can no longer be approved.", flash[:alert]
    end

    it "manager cannot deny a cancelled request" do
      @pending_request.discard
      sign_in @manager
      patch deny_time_off_request_path(@pending_request), params: { comment: "Too late" }
      assert_redirected_to time_off_request_path(@pending_request)
      assert_equal "pending", @pending_request.reload.status
      assert_equal "This request can no longer be denied.", flash[:alert]
    end
  end
end
