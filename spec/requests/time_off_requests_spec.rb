require 'rails_helper'

RSpec.describe "TimeOffRequests", type: :request do
  include ActiveJob::TestHelper

  before do
    @company = create(:company)
    @manager = create(:user, role: :manager, company: @company, first_name: "Mike", last_name: "Boss")
    @admin = create(:user, role: :admin, company: @company, first_name: "Ada", last_name: "Admin")
    @employee = create(:user, role: :employee, company: @company, manager: @manager, first_name: "Erin", last_name: "Worker")
    sign_in @employee
  end

  describe "GET /index" do
    it "returns http success and includes the created request" do
      create(:time_off_request, user: @employee, leave_type: :personal)
      get time_off_requests_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Personal")
      expect(response.body).to include(@employee.full_name)
      expect(response.body.scan(/<tr[\s>]/).count).to eq(2)
    end

    it "hides cancelled requests by default" do
      create(:time_off_request, user: @employee, leave_type: :vacation)
      cancelled = create(:time_off_request, user: @employee, leave_type: :sick, start_date: Date.tomorrow + 10.days, end_date: Date.tomorrow + 12.days)
      cancelled.discard

      get time_off_requests_path

      expect(response.body).to include("Vacation")
      expect(response.body).not_to include("bg-dark\">Cancelled")
      expect(response.body.scan(/<tr[\s>]/).count).to eq(2)
      expect(response.body).to include("Show Cancelled")
    end

    it "shows cancelled requests when include_cancelled=true" do
      create(:time_off_request, user: @employee, leave_type: :vacation)
      cancelled = create(:time_off_request, user: @employee, leave_type: :sick, start_date: Date.tomorrow + 10.days, end_date: Date.tomorrow + 12.days)
      cancelled.discard

      get time_off_requests_path(include_cancelled: true)

      expect(response.body).to include("Vacation")
      expect(response.body).to include("bg-dark\">Cancelled")
      expect(response.body).to include("table-secondary")
      expect(response.body.scan(/<tr[\s>]/).count).to eq(3)
      expect(response.body).to include("Hide Cancelled")
    end

    context "as a manager" do
      before { sign_in @manager }

      it "defaults to team view and shows only direct report requests" do
        create(:time_off_request, user: @manager, leave_type: :personal)
        create(:time_off_request, user: @employee, leave_type: :sick)
        get time_off_requests_path

        expect(response).to have_http_status(:success)
        expect(response.body).to include("Sick")
        expect(response.body).to include("Direct Report")
        expect(response.body).not_to include("Personal")
        expect(response.body.scan(/<tr[\s>]/).count).to eq(2)
      end

      it "supports owner filter for mine and team on index" do
        create(:time_off_request, user: @manager, leave_type: :personal)
        create(:time_off_request, user: @employee, leave_type: :sick, start_date: Date.tomorrow + 10.days, end_date: Date.tomorrow + 12.days)

        get time_off_requests_path(owner: "mine")
        expect(response).to have_http_status(:success)
        expect(response.body).to include(@manager.full_name)
        expect(response.body).not_to include(@employee.full_name)

        get time_off_requests_path(owner: "team")
        expect(response).to have_http_status(:success)
        expect(response.body).not_to include(@manager.full_name)
        expect(response.body).to include(@employee.full_name)
      end
    end

    context "as an admin" do
      before { sign_in @admin }

      it "shows all requests in the company" do
        create(:time_off_request, user: @employee, leave_type: :vacation)
        create(:time_off_request, user: @manager, leave_type: :personal)
        get time_off_requests_path

        expect(response).to have_http_status(:success)
        expect(response.body).to include(@employee.full_name)
        expect(response.body).to include(@manager.full_name)
        expect(response.body.scan(/<tr[\s>]/).count).to eq(3)
      end

      it "supports owner filter for mine and team on index" do
        create(:time_off_request, user: @admin, leave_type: :personal)
        create(:time_off_request, user: @employee, leave_type: :vacation, start_date: Date.tomorrow + 10.days, end_date: Date.tomorrow + 12.days)
        create(:time_off_request, user: @manager, leave_type: :sick, start_date: Date.tomorrow + 15.days, end_date: Date.tomorrow + 17.days)

        get time_off_requests_path(owner: "mine")
        expect(response).to have_http_status(:success)
        expect(response.body).to include(@admin.full_name)
        expect(response.body).not_to include(@employee.full_name)
        expect(response.body).not_to include(@manager.full_name)

        get time_off_requests_path(owner: "team")
        expect(response).to have_http_status(:success)
        expect(response.body).not_to include(@admin.full_name)
        expect(response.body).to include(@employee.full_name)
        expect(response.body).to include(@manager.full_name)
      end
    end
  end

  describe "GET /show" do
    it "displays the request details" do
      time_off_request = create(:time_off_request, user: @employee, leave_type: :vacation, reason: "Beach trip")
      get time_off_request_path(time_off_request)

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Request Details")
      expect(response.body).to include(@employee.full_name)
      expect(response.body).to include("Vacation")
      expect(response.body).to include("Beach trip")
      expect(response.body).to include("Pending")
    end
  end

  describe "POST /create" do
    it "creates a new TimeOffRequest with valid parameters and redirects" do
      valid_params = { time_off_request: { start_date: Date.tomorrow, end_date: Date.tomorrow + 2.days, leave_type: "vacation", reason: "Vacation" } }

      expect {
        post time_off_requests_path, params: valid_params
      }.to change(TimeOffRequest, :count).by(1)
      expect(response).to redirect_to(time_off_request_path(TimeOffRequest.last))
    end

    it "does not create with invalid parameters and re-renders new" do
      invalid_params = { time_off_request: { start_date: nil, end_date: nil, leave_type: "" } }

      expect {
        post time_off_requests_path, params: invalid_params
      }.to change(TimeOffRequest, :count).by(0)
      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe "GET /edit" do
    it "displays the edit form with existing values for a pending request" do
      time_off_request = create(:time_off_request, user: @employee, status: :pending, leave_type: :sick, reason: "Flu")
      get edit_time_off_request_path(time_off_request)

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Edit Time Off Request")
      expect(response.body).to include("Flu")
      expect(response.body).to include("Update Request")
    end
  end

  describe "PATCH /update" do
    it "updates a pending request, sends a resubmission email, and creates a PaperTrail version" do
      time_off_request = create(:time_off_request, user: @employee, reason: "Old Reason", status: :pending)

      expect {
        perform_enqueued_jobs do
          patch time_off_request_path(time_off_request), params: { time_off_request: { reason: "New Reason" } }
        end
      }.to change { ActionMailer::Base.deliveries.count }.by(1)
        .and change(PaperTrail::Version, :count).by(1)

      time_off_request.reload
      expect(time_off_request.reason).to eq("New Reason")
      expect(time_off_request.status).to eq("pending")
      expect(response).to redirect_to(time_off_request_path(time_off_request))
    end

    it "resubmits a denied request, changes status to pending, sends email, and creates audit trail" do
      time_off_request = create(:time_off_request, user: @employee, reason: "Old Reason", status: :denied)

      expect {
        perform_enqueued_jobs do
          patch time_off_request_path(time_off_request), params: { time_off_request: { reason: "Fixed Reason" } }
        end
      }.to change(PaperTrail::Version, :count).by(1)
       .and change(RequestResponse, :count).by(0)
       .and change { ActionMailer::Base.deliveries.count }.by(1)

      time_off_request.reload
      expect(time_off_request.reason).to eq("Fixed Reason")
      expect(time_off_request.status).to eq("pending")

      version = PaperTrail::Version.last
      expect(version.changeset['status']).to eq(['denied', 'pending'])
      expect(version.changeset['reason']).to eq(['Old Reason', 'Fixed Reason'])

      expect(response).to redirect_to(time_off_request_path(time_off_request))
    end

    it "renders edit with unprocessable_content for invalid parameters" do
      time_off_request = create(:time_off_request, user: @employee, status: :pending)
      patch time_off_request_path(time_off_request), params: { time_off_request: { start_date: nil } }
      expect(response).to have_http_status(:unprocessable_content)
    end

    it "allows the first overlapping denied request to resubmit and blocks the second until overlap is fixed" do
      first_denied = create(
        :time_off_request,
        user: @employee,
        status: :denied,
        start_date: Date.tomorrow + 5.days,
        end_date: Date.tomorrow + 7.days,
        reason: "First denied request"
      )
      second_denied = create(
        :time_off_request,
        user: @employee,
        status: :denied,
        start_date: Date.tomorrow + 6.days,
        end_date: Date.tomorrow + 8.days,
        reason: "Second denied request"
      )

      patch time_off_request_path(first_denied), params: { time_off_request: { reason: "Resubmit first denied request" } }
      expect(response).to redirect_to(time_off_request_path(first_denied))
      expect(first_denied.reload.status).to eq("pending")

      patch time_off_request_path(second_denied), params: { time_off_request: { reason: "Resubmit second denied request" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("overlaps with an existing time off request")
      expect(second_denied.reload.status).to eq("denied")
    end
  end

  describe "DELETE /destroy" do
    it "soft deletes the request" do
      time_off_request = create(:time_off_request, user: @employee, status: :pending)

      expect {
        delete time_off_request_path(time_off_request)
      }.to change(TimeOffRequest.kept, :count).by(-1)
      expect(time_off_request.reload.discarded?).to be true
      expect(response).to redirect_to(time_off_requests_path)
    end
  end

  describe "Authorization" do
    it "redirects with an alert when accessing another company's request" do
      other_company = create(:company)
      other_employee = create(:user, role: :employee, company: other_company)
      other_request = create(:time_off_request, user: other_employee)

      get time_off_request_path(other_request)
      expect(response).to redirect_to(root_path)
      follow_redirect!
      expect(response.body).to include("You are not authorized to perform this action")
    end

    it "prevents an employee from editing another employee's request" do
      other_employee = create(:user, role: :employee, company: @company, manager: @manager)
      other_request = create(:time_off_request, user: other_employee, status: :pending)

      get edit_time_off_request_path(other_request)
      expect(response).to redirect_to(root_path)
    end

    it "prevents an employee from approving a request" do
      time_off_request = create(:time_off_request, user: @employee, status: :pending)

      patch approve_time_off_request_path(time_off_request), params: { comment: "Self approve" }
      expect(response).to redirect_to(root_path)
      expect(time_off_request.reload.status).to eq("pending")
    end

    it "prevents an employee from denying a request" do
      time_off_request = create(:time_off_request, user: @employee, status: :pending)

      patch deny_time_off_request_path(time_off_request), params: { comment: "Self deny" }
      expect(response).to redirect_to(root_path)
      expect(time_off_request.reload.status).to eq("pending")
    end

    it "prevents editing an approved request" do
      time_off_request = create(:time_off_request, user: @employee, status: :approved)

      patch time_off_request_path(time_off_request), params: { time_off_request: { reason: "Changed" } }
      expect(response).to redirect_to(root_path)
      expect(time_off_request.reload.reason).not_to eq("Changed")
    end

    it "prevents cancelling an approved request" do
      time_off_request = create(:time_off_request, user: @employee, status: :approved)

      expect {
        delete time_off_request_path(time_off_request)
      }.not_to change { time_off_request.reload.discarded? }
      expect(response).to redirect_to(root_path)
    end

    it "prevents cancelling a denied request" do
      time_off_request = create(:time_off_request, user: @employee, status: :denied)

      expect {
        delete time_off_request_path(time_off_request)
      }.not_to change { time_off_request.reload.discarded? }
      expect(response).to redirect_to(root_path)
    end
  end

  describe "Manager actions" do
    before { sign_in @manager }

    describe "PATCH /approve" do
      it "approves the request and creates a response" do
        time_off_request = create(:time_off_request, user: @employee, status: :pending)

        expect {
          patch approve_time_off_request_path(time_off_request), params: { comment: "Looks good" }
        }.to change(RequestResponse, :count).by(1)

        time_off_request.reload
        expect(time_off_request.status).to eq("approved")
        expect(time_off_request.request_responses.last.comment).to eq("Looks good")
        expect(response).to redirect_to(time_off_request_path(time_off_request))
      end
    end

    describe "PATCH /deny" do
      it "denies the request and creates a response" do
        time_off_request = create(:time_off_request, user: @employee, status: :pending)

        expect {
          patch deny_time_off_request_path(time_off_request), params: { comment: "Too busy" }
        }.to change(RequestResponse, :count).by(1)

        time_off_request.reload
        expect(time_off_request.status).to eq("denied")
        expect(time_off_request.request_responses.last.comment).to eq("Too busy")
        expect(response).to redirect_to(time_off_request_path(time_off_request))
      end

      it "fails to deny without a comment and shows alert" do
        time_off_request = create(:time_off_request, user: @employee, status: :pending)

        expect {
          patch deny_time_off_request_path(time_off_request), params: { comment: "" }
        }.not_to change(RequestResponse, :count)

        time_off_request.reload
        expect(time_off_request.status).to eq("pending")
        expect(response).to redirect_to(time_off_request_path(time_off_request))
        follow_redirect!
        expect(response.body).to include("Could not deny request")
      end
    end

    describe "PATCH /approve (without comment)" do
      it "approves the request even without a comment" do
        time_off_request = create(:time_off_request, user: @employee, status: :pending)

        expect {
          patch approve_time_off_request_path(time_off_request), params: { comment: "" }
        }.to change(RequestResponse, :count).by(1)

        expect(time_off_request.reload.status).to eq("approved")
        expect(response).to redirect_to(time_off_request_path(time_off_request))
      end
    end

    describe "status transition edge cases" do
      it "prevents approving an already-approved request" do
        time_off_request = create(:time_off_request, user: @employee, status: :approved)

        patch approve_time_off_request_path(time_off_request), params: { comment: "Double approve" }
        expect(response).to redirect_to(root_path)
      end

      it "prevents denying an already-denied request" do
        time_off_request = create(:time_off_request, user: @employee, status: :denied)

        patch deny_time_off_request_path(time_off_request), params: { comment: "Double deny" }
        expect(response).to redirect_to(root_path)
      end

      it "prevents approving an already-denied request" do
        time_off_request = create(:time_off_request, user: @employee, status: :denied)

        patch approve_time_off_request_path(time_off_request), params: { comment: "Override deny" }
        expect(response).to redirect_to(root_path)
        expect(time_off_request.reload.status).to eq("denied")
      end

      it "prevents a manager from approving a request not from their direct report" do
        other_manager = create(:user, role: :manager, company: @company)
        other_employee = create(:user, role: :employee, company: @company, manager: other_manager)
        time_off_request = create(:time_off_request, user: other_employee, status: :pending)

        patch approve_time_off_request_path(time_off_request), params: { comment: "Not my report" }
        expect(response).to redirect_to(root_path)
        expect(time_off_request.reload.status).to eq("pending")
      end
    end
  end
end
