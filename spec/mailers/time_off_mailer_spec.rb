require "rails_helper"

RSpec.describe TimeOffMailer, type: :mailer do
  before do
    @company = create(:company)
    @manager = create(:user, role: :manager, company: @company)
    @employee = create(:user, role: :employee, manager: @manager, company: @company)
    @time_off_request = create(:time_off_request, user: @employee, status: :approved)
  end

  describe "status_update" do
    it "renders the headers" do
      mail = TimeOffMailer.with(request: @time_off_request).status_update
      expect(mail.subject).to eq("Time Off Request Approved")
      expect(mail.to).to eq([@employee.email])
      expect(mail.from).to eq(["from@example.com"])
    end

    it "renders the body" do
      mail = TimeOffMailer.with(request: @time_off_request).status_update
      expect(mail.body.encoded).to include(@employee.first_name)
      expect(mail.body.encoded).to include("approved")
    end
  end

  describe "submitted" do
    context "for a new request (no changes)" do
      it "uses the 'New' subject and body" do
        mail = TimeOffMailer.with(request: @time_off_request).submitted
        expect(mail.subject).to eq("New Time Off Request from #{@employee.full_name}")
        expect(mail.to).to eq([@manager.email])
        expect(mail.body.encoded).to include("has submitted a new time off request")
        expect(mail.body.encoded).not_to include("What changed")
      end
    end

    context "for a resubmitted request (with changes)" do
      it "uses the 'Updated' subject and includes a diff of what changed" do
        changes = { "reason" => ["Old reason", "New reason"], "start_date" => [Date.tomorrow, Date.tomorrow + 3.days] }
        mail = TimeOffMailer.with(request: @time_off_request, changes: changes).submitted

        expect(mail.subject).to eq("Updated Time Off Request from #{@employee.full_name}")
        expect(mail.to).to eq([@manager.email])
        expect(mail.body.encoded).to include("edited and resubmitted")
        expect(mail.body.encoded).to include("What changed")
        expect(mail.body.encoded).to include("Old reason")
        expect(mail.body.encoded).to include("New reason")
      end
    end
  end
end
