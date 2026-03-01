require "test_helper"

class TimeOffRequests::UpdateServiceTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper
  include ActionMailer::TestHelper

  setup do
    @company  = create(:company)
    @manager  = create(:user, company: @company, role: :manager)
    @employee = create(:user, company: @company, role: :employee, manager: @manager)
    @request  = create(:time_off_request, user: @employee, reason: "Original reason")
  end

  describe "#call" do
    describe "pending request" do
      it "updates attributes" do
        svc = TimeOffRequests::UpdateService.new(@request, @employee, { reason: "New reason" })
        svc.call
        assert_equal "New reason", @request.reload.reason
      end

      it "keeps status pending" do
        svc = TimeOffRequests::UpdateService.new(@request, @employee, { reason: "New reason" })
        svc.call
        assert @request.reload.pending?
      end

      it "enqueues a submitted email" do
        svc = TimeOffRequests::UpdateService.new(@request, @employee, { reason: "New reason" })
        assert_enqueued_emails 1 do
          svc.call
        end
      end

      it "creates a PaperTrail version" do
        svc = TimeOffRequests::UpdateService.new(@request, @employee, { reason: "New reason" })
        assert_difference "@request.versions.count", 1 do
          svc.call
        end
      end
    end

    describe "denied request" do
      before { @request.denied! }

      it "changes status to pending" do
        svc = TimeOffRequests::UpdateService.new(@request, @employee, { reason: "Updated reason" })
        svc.call
        assert @request.reload.pending?
      end

      it "records the status change in PaperTrail" do
        svc = TimeOffRequests::UpdateService.new(@request, @employee, { reason: "Updated reason" })
        svc.call
        changeset = @request.versions.last.changeset
        assert_includes changeset.keys, "status"
      end
    end

    describe "invalid params" do
      it "returns false" do
        svc = TimeOffRequests::UpdateService.new(@request, @employee, { start_date: nil })
        refute svc.call
      end

      it "does not change the request" do
        original_reason = @request.reason
        svc = TimeOffRequests::UpdateService.new(@request, @employee, { start_date: nil })
        svc.call
        assert_equal original_reason, @request.reload.reason
      end
    end

    describe "updating dates" do
      it "updates start and end dates" do
        new_start = Date.new(2026, 4, 6)
        new_end   = Date.new(2026, 4, 10)
        svc = TimeOffRequests::UpdateService.new(@request, @employee, { start_date: new_start, end_date: new_end })
        svc.call
        @request.reload
        assert_equal new_start, @request.start_date
        assert_equal new_end, @request.end_date
      end
    end
  end
end
