require 'rails_helper'

RSpec.describe TimeOffRequests::DenyService do
  include ActiveJob::TestHelper

  let(:company) { create(:company) }
  let(:manager) { create(:user, role: :manager, company: company) }
  let(:employee) { create(:user, role: :employee, company: company, manager: manager) }
  let(:time_off_request) { create(:time_off_request, user: employee, status: :pending) }

  subject { described_class.new(time_off_request, manager, comment) }

  describe "#call" do
    context "with a valid comment" do
      let(:comment) { "Team is short-staffed that week" }

      it "denies the request" do
        expect(subject.call).to be true
        expect(time_off_request.reload).to be_denied
      end

      it "creates a denied response with the comment" do
        expect { subject.call }.to change(RequestResponse, :count).by(1)

        response = time_off_request.request_responses.last
        expect(response.user).to eq(manager)
        expect(response.status).to eq("denied")
        expect(response.comment).to eq("Team is short-staffed that week")
      end

      it "enqueues a status_update email" do
        expect { subject.call }.to have_enqueued_mail(TimeOffMailer, :status_update)
      end
    end

    context "with a blank comment" do
      let(:comment) { "" }

      it "returns false without changing status" do
        expect(subject.call).to be false
        expect(time_off_request.reload).to be_pending
      end

      it "does not create a response" do
        expect { subject.call }.not_to change(RequestResponse, :count)
      end

      it "does not send an email" do
        expect { subject.call }.not_to have_enqueued_mail(TimeOffMailer)
      end
    end

    context "with a nil comment" do
      let(:comment) { nil }

      it "returns false" do
        expect(subject.call).to be false
        expect(time_off_request.reload).to be_pending
      end
    end

    context "pessimistic locking guard" do
      it "returns false if the request was already approved" do
        time_off_request.approved!
        service = described_class.new(time_off_request, manager, "Too late")

        expect(service.call).to be false
        expect(time_off_request.reload).to be_approved
        expect(time_off_request.request_responses.count).to eq(0)
      end

      it "returns false if the request was already denied" do
        time_off_request.denied!
        service = described_class.new(time_off_request, manager, "Double deny")

        expect(service.call).to be false
        expect(time_off_request.request_responses.count).to eq(0)
      end

      it "does not send email when guard rejects" do
        time_off_request.approved!
        service = described_class.new(time_off_request, manager, "Late deny")

        expect { service.call }.not_to have_enqueued_mail(TimeOffMailer)
      end
    end

    context "when transaction fails" do
      let(:comment) { "Valid reason" }

      it "returns false and adds errors" do
        allow(time_off_request).to receive(:denied!).and_raise(
          ActiveRecord::RecordInvalid.new(time_off_request)
        )

        expect(subject.call).to be false
        expect(time_off_request.errors[:base]).to be_present
      end

      it "does not send an email on failure" do
        allow(time_off_request).to receive(:denied!).and_raise(
          ActiveRecord::RecordInvalid.new(time_off_request)
        )

        expect { subject.call }.not_to have_enqueued_mail(TimeOffMailer)
      end
    end
  end
end
