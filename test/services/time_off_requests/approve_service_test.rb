require "test_helper"

class TimeOffRequests::ApproveServiceTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper
  include ActionMailer::TestHelper

  # Mon Mar 2 – Fri Mar 6, 2026 → 5 business days
  setup do
    @company  = create(:company)
    @manager  = create(:user, company: @company, role: :manager)
    @employee = create(:user, company: @company, role: :employee, manager: @manager)
    @request  = create(:time_off_request, user: @employee, start_date: Date.new(2026, 3, 2), end_date: Date.new(2026, 3, 6))
    @service  = TimeOffRequests::ApproveService.new(@request, @manager, "Looks good")
  end

  describe "#call" do
    describe "successful approval" do
      before { @service.call }

      it "approves the request" do
        assert @request.reload.approved?
      end

      it "creates a request response with correct attributes" do
        assert_equal 1, @request.request_responses.count
        response = @request.request_responses.last
        assert_equal @manager, response.user
        assert_equal "approved", response.status
        assert_equal "Looks good", response.comment
      end
    end

    describe "default comment" do
      it "uses 'Approved' when comment is blank" do
        svc = TimeOffRequests::ApproveService.new(@request, @manager, "")
        svc.call
        assert_equal "Approved", @request.request_responses.last.comment
      end

      it "uses 'Approved' when comment is nil" do
        svc = TimeOffRequests::ApproveService.new(@request, @manager, nil)
        svc.call
        assert_equal "Approved", @request.request_responses.last.comment
      end
    end

    describe "email" do
      it "enqueues a status_update email" do
        assert_enqueued_emails 1 do
          @service.call
        end
      end
    end

    describe "balance deduction" do
      it "deducts business days from leave balance" do
        @service.call
        balance = LeaveBalance.find_by(user: @employee, leave_type: :vacation, year: 2026)
        assert_equal 5, balance.used_days
      end

      it "increments existing used_days" do
        balance = @employee.leave_balances.find_by!(leave_type: :vacation, year: 2026)
        balance.update!(used_days: 3)
        @service.call
        assert_equal 8, balance.reload.used_days
      end

      it "excludes company holidays" do
        create(:company_date, :holiday, company: @company, date: Date.new(2026, 3, 4))
        @service.call
        balance = LeaveBalance.find_by(user: @employee, leave_type: :vacation, year: 2026)
        assert_equal 4, balance.used_days
      end

      it "does not deduct for a weekends-only span" do
        balance = @employee.leave_balances.find_by!(leave_type: :vacation, year: 2026)
        original_used = balance.used_days
        weekend_req = create(:time_off_request, user: @employee, start_date: Date.new(2026, 3, 7), end_date: Date.new(2026, 3, 8))
        svc = TimeOffRequests::ApproveService.new(weekend_req, @manager, "ok")
        svc.call
        assert_equal original_used, balance.reload.used_days
      end
    end

    describe "pessimistic lock guard" do
      it "returns false if already approved" do
        @request.approved!
        refute @service.call
      end

      it "returns false if already denied" do
        @request.denied!
        refute @service.call
      end

      it "does not enqueue email when guard rejects" do
        @request.approved!
        assert_no_enqueued_emails { @service.call }
      end

      it "does not change balance when guard rejects" do
        @request.approved!
        balance = @employee.leave_balances.find_by!(leave_type: :vacation, year: 2026)
        original_used = balance.used_days
        @service.call
        assert_equal original_used, balance.reload.used_days
      end
    end

  end
end
