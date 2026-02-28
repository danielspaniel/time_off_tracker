require 'rails_helper'

RSpec.describe TimeOffRequests::UpdateService do
  include ActiveJob::TestHelper

  let(:company) { create(:company) }
  let(:manager) { create(:user, role: :manager, company: company) }
  let(:employee) { create(:user, role: :employee, company: company, manager: manager) }

  subject { described_class.new(time_off_request, employee, params) }

  describe "#call" do
    context "updating a pending request" do
      let(:time_off_request) { create(:time_off_request, user: employee, reason: "Old reason", status: :pending) }
      let(:params) { ActionController::Parameters.new(reason: "New reason").permit! }

      it "updates the request attributes" do
        expect(subject.call).to be true
        expect(time_off_request.reload.reason).to eq("New reason")
      end

      it "keeps the status as pending" do
        subject.call
        expect(time_off_request.reload).to be_pending
      end

      it "enqueues a submitted email with changes" do
        expect { subject.call }.to have_enqueued_mail(TimeOffMailer, :submitted)
      end

      it "creates a PaperTrail version" do
        time_off_request # force creation before measuring
        expect { subject.call }.to change(PaperTrail::Version, :count).by(1)
      end
    end

    context "resubmitting a denied request" do
      let(:time_off_request) { create(:time_off_request, user: employee, reason: "Denied reason", status: :denied) }
      let(:params) { ActionController::Parameters.new(reason: "Fixed reason").permit! }

      it "changes status from denied to pending" do
        expect(subject.call).to be true

        time_off_request.reload
        expect(time_off_request).to be_pending
        expect(time_off_request.reason).to eq("Fixed reason")
      end

      it "records the status change in PaperTrail" do
        subject.call

        version = time_off_request.versions.last
        expect(version.changeset["status"]).to eq(["denied", "pending"])
      end
    end

    context "with invalid parameters" do
      let(:time_off_request) { create(:time_off_request, user: employee, status: :pending) }
      let(:params) { ActionController::Parameters.new(start_date: nil).permit! }

      it "returns false" do
        expect(subject.call).to be false
      end

      it "does not change the request" do
        original_start_date = time_off_request.start_date
        subject.call
        expect(time_off_request.reload.start_date).to eq(original_start_date)
      end
    end

    context "updating dates" do
      let(:time_off_request) { create(:time_off_request, user: employee, status: :pending) }
      let(:new_start) { Date.tomorrow + 5.days }
      let(:new_end) { Date.tomorrow + 7.days }
      let(:params) { ActionController::Parameters.new(start_date: new_start, end_date: new_end).permit! }

      it "updates start and end dates" do
        expect(subject.call).to be true
        time_off_request.reload
        expect(time_off_request.start_date).to eq(new_start)
        expect(time_off_request.end_date).to eq(new_end)
      end
    end
  end
end
