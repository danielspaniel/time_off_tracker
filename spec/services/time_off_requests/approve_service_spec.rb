require 'rails_helper'

RSpec.describe TimeOffRequests::ApproveService do
  include ActiveJob::TestHelper

  let(:company) { create(:company) }
  let(:manager) { create(:user, role: :manager, company: company) }
  let(:employee) { create(:user, role: :employee, company: company, manager: manager) }
  let(:time_off_request) { create(:time_off_request, user: employee, status: :pending, leave_type: :vacation) }

  subject { described_class.new(time_off_request, manager, comment) }

  describe "#call" do
    let(:comment) { "Enjoy your time off!" }

    it "approves the request and creates a response" do
      expect(subject.call).to be true

      time_off_request.reload
      expect(time_off_request).to be_approved
      expect(time_off_request.request_responses.count).to eq(1)

      response = time_off_request.request_responses.last
      expect(response.user).to eq(manager)
      expect(response.status).to eq("approved")
      expect(response.comment).to eq("Enjoy your time off!")
    end

    it "uses 'Approved' as default comment when blank" do
      service = described_class.new(time_off_request, manager, "")
      service.call

      expect(time_off_request.request_responses.last.comment).to eq("Approved")
    end

    it "uses 'Approved' as default comment when nil" do
      service = described_class.new(time_off_request, manager, nil)
      service.call

      expect(time_off_request.request_responses.last.comment).to eq("Approved")
    end

    it "enqueues a status_update email" do
      expect {
        subject.call
      }.to have_enqueued_mail(TimeOffMailer, :status_update)
    end

    context "balance deduction" do
      it "deducts business days from the leave balance" do
        subject.call

        balance = LeaveBalance.find_by(user: employee, leave_type: :vacation, year: time_off_request.start_date.year)
        expected_days = BusinessDaysCalculator.call(time_off_request.start_date, time_off_request.end_date)
        expect(balance).to be_present
        expect(balance.used_days).to eq(expected_days)
      end

      it "creates a leave balance if one does not exist" do
        expect {
          subject.call
        }.to change(LeaveBalance, :count).by(1)

        balance = LeaveBalance.last
        expect(balance.user).to eq(employee)
        expect(balance.leave_type).to eq("vacation")
        expect(balance.total_days).to eq(15)
      end

      it "increments an existing leave balance" do
        balance = create(:leave_balance, user: employee, leave_type: :vacation, year: time_off_request.start_date.year, used_days: 3)
        expected_days = BusinessDaysCalculator.call(time_off_request.start_date, time_off_request.end_date)

        subject.call

        expect(balance.reload.used_days).to eq(3 + expected_days)
      end

      it "excludes company holidays from deduction" do
        holiday_date = time_off_request.start_date
        holiday_date += 1.day until holiday_date.on_weekday?
        create(:company_date, :holiday, company: company, date: holiday_date)

        subject.call

        balance = LeaveBalance.find_by(user: employee, leave_type: :vacation, year: time_off_request.start_date.year)
        days_without_holiday = BusinessDaysCalculator.call(
          time_off_request.start_date,
          time_off_request.end_date,
          holidays: [holiday_date]
        )
        expect(balance.used_days).to eq(days_without_holiday)
      end

      it "does not deduct when request spans only weekends" do
        saturday = Date.tomorrow
        saturday += 1.day until saturday.saturday?
        sunday = saturday + 1.day

        weekend_request = create(:time_off_request, user: employee, start_date: saturday, end_date: sunday, status: :pending)
        service = described_class.new(weekend_request, manager, "Ok")

        expect { service.call }.not_to change(LeaveBalance, :count)
      end
    end

    context "pessimistic locking guard" do
      it "returns false if the request was already approved" do
        time_off_request.approved!
        service = described_class.new(time_off_request, manager, "Late approval")

        expect(service.call).to be false
        expect(time_off_request.request_responses.count).to eq(0)
      end

      it "returns false if the request was already denied" do
        time_off_request.denied!
        service = described_class.new(time_off_request, manager, "Override")

        expect(service.call).to be false
        expect(time_off_request.reload).to be_denied
      end

      it "does not send email when guard rejects" do
        time_off_request.approved!
        service = described_class.new(time_off_request, manager, "Late")

        expect { service.call }.not_to have_enqueued_mail(TimeOffMailer)
      end

      it "does not deduct balance when guard rejects" do
        time_off_request.approved!
        service = described_class.new(time_off_request, manager, "Late")

        expect { service.call }.not_to change(LeaveBalance, :count)
      end
    end

    context "when transaction fails" do
      it "returns false and adds errors" do
        allow(time_off_request).to receive(:approved!).and_raise(
          ActiveRecord::RecordInvalid.new(time_off_request)
        )

        expect(subject.call).to be false
        expect(time_off_request.errors[:base]).to be_present
      end

      it "does not send an email on failure" do
        allow(time_off_request).to receive(:approved!).and_raise(
          ActiveRecord::RecordInvalid.new(time_off_request)
        )

        expect { subject.call }.not_to have_enqueued_mail(TimeOffMailer)
      end
    end
  end
end
