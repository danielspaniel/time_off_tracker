require "test_helper"

class TimeOffRequests::DenyServiceTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper
  include ActionMailer::TestHelper

  setup do
    @company  = create(:company)
    @manager  = create(:user, company: @company, role: :manager)
    @employee = create(:user, company: @company, role: :employee, manager: @manager)
    @request  = create(:time_off_request, user: @employee)
    @service  = TimeOffRequests::DenyService.new(@request, @manager, "Not enough coverage")
  end

  describe "#call" do
    describe "valid comment" do
      it "denies the request" do
        @service.call
        assert @request.reload.denied?
      end

      it "creates a denied response" do
        @service.call
        assert_equal 1, @request.request_responses.count
        response = @request.request_responses.last
        assert_equal @manager, response.user
        assert_equal "denied", response.status
        assert_equal "Not enough coverage", response.comment
      end

      it "enqueues a status_update email" do
        assert_enqueued_emails 1 do
          @service.call
        end
      end
    end

    describe "blank comment" do
      setup do
        @blank_service = TimeOffRequests::DenyService.new(@request, @manager, "")
      end

      it "returns false" do
        refute @blank_service.call
      end

      it "does not change status" do
        @blank_service.call
        assert @request.reload.pending?
      end

      it "does not create a response" do
        assert_no_difference "RequestResponse.count" do
          @blank_service.call
        end
      end

      it "does not enqueue email" do
        assert_no_enqueued_emails { @blank_service.call }
      end
    end

    describe "nil comment" do
      it "returns false" do
        svc = TimeOffRequests::DenyService.new(@request, @manager, nil)
        refute svc.call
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
    end

  end
end
