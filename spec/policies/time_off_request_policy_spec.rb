require 'rails_helper'

RSpec.describe TimeOffRequestPolicy do
  let(:company) { create(:company) }
  let(:other_company) { create(:company) }
  let(:admin) { create(:user, role: :admin, company: company) }
  let(:manager) { create(:user, role: :manager, company: company) }
  let(:other_manager) { create(:user, role: :manager, company: company) }
  let(:employee) { create(:user, role: :employee, company: company, manager: manager) }
  let(:other_employee) { create(:user, role: :employee, company: company, manager: other_manager) }
  let(:foreign_employee) { create(:user, role: :employee, company: other_company) }

  let(:pending_request) { create(:time_off_request, user: employee, status: :pending) }
  let(:approved_request) { create(:time_off_request, user: employee, status: :approved) }
  let(:denied_request) { create(:time_off_request, user: employee, status: :denied, start_date: Date.tomorrow + 10.days, end_date: Date.tomorrow + 12.days) }
  let(:foreign_request) { create(:time_off_request, user: foreign_employee) }

  describe "#show?" do
    it "allows the request owner" do
      expect(described_class.new(pending_request, user: employee)).to be_allowed_to(:show?)
    end

    it "allows the owner's manager" do
      expect(described_class.new(pending_request, user: manager)).to be_allowed_to(:show?)
    end

    it "allows an admin from the same company" do
      expect(described_class.new(pending_request, user: admin)).to be_allowed_to(:show?)
    end

    it "denies a manager who is not the owner's manager" do
      expect(described_class.new(pending_request, user: other_manager)).not_to be_allowed_to(:show?)
    end

    it "denies another employee" do
      expect(described_class.new(pending_request, user: other_employee)).not_to be_allowed_to(:show?)
    end

    it "denies users from another company" do
      expect(described_class.new(pending_request, user: foreign_employee)).not_to be_allowed_to(:show?)
    end
  end

  describe "#update?" do
    it "allows the owner to update a pending request" do
      expect(described_class.new(pending_request, user: employee)).to be_allowed_to(:update?)
    end

    it "allows the owner to update a denied request (resubmit)" do
      expect(described_class.new(denied_request, user: employee)).to be_allowed_to(:update?)
    end

    it "denies updating an approved request" do
      expect(described_class.new(approved_request, user: employee)).not_to be_allowed_to(:update?)
    end

    it "denies another user from updating" do
      expect(described_class.new(pending_request, user: other_employee)).not_to be_allowed_to(:update?)
    end

    it "denies a manager from updating an employee's request" do
      expect(described_class.new(pending_request, user: manager)).not_to be_allowed_to(:update?)
    end

    it "denies users from another company" do
      expect(described_class.new(pending_request, user: foreign_employee)).not_to be_allowed_to(:update?)
    end
  end

  describe "#destroy?" do
    it "allows the owner to cancel a pending request" do
      expect(described_class.new(pending_request, user: employee)).to be_allowed_to(:destroy?)
    end

    it "denies cancelling an approved request" do
      expect(described_class.new(approved_request, user: employee)).not_to be_allowed_to(:destroy?)
    end

    it "denies cancelling a denied request" do
      expect(described_class.new(denied_request, user: employee)).not_to be_allowed_to(:destroy?)
    end

    it "denies another user from cancelling" do
      expect(described_class.new(pending_request, user: other_employee)).not_to be_allowed_to(:destroy?)
    end
  end

  describe "#approve?" do
    it "allows the employee's manager to approve a pending request" do
      expect(described_class.new(pending_request, user: manager)).to be_allowed_to(:approve?)
    end

    it "allows an admin to approve" do
      expect(described_class.new(pending_request, user: admin)).to be_allowed_to(:approve?)
    end

    it "denies a manager who is not the owner's manager" do
      expect(described_class.new(pending_request, user: other_manager)).not_to be_allowed_to(:approve?)
    end

    it "denies the request owner (self-approval)" do
      expect(described_class.new(pending_request, user: employee)).not_to be_allowed_to(:approve?)
    end

    it "denies approving an already approved request" do
      expect(described_class.new(approved_request, user: manager)).not_to be_allowed_to(:approve?)
    end

    it "denies approving an already denied request" do
      expect(described_class.new(denied_request, user: manager)).not_to be_allowed_to(:approve?)
    end

    it "denies users from another company" do
      expect(described_class.new(pending_request, user: foreign_employee)).not_to be_allowed_to(:approve?)
    end
  end

  describe "#deny?" do
    it "allows the employee's manager to deny a pending request" do
      expect(described_class.new(pending_request, user: manager)).to be_allowed_to(:deny?)
    end

    it "allows an admin to deny" do
      expect(described_class.new(pending_request, user: admin)).to be_allowed_to(:deny?)
    end

    it "denies a non-managing manager" do
      expect(described_class.new(pending_request, user: other_manager)).not_to be_allowed_to(:deny?)
    end

    it "denies the owner (self-denial)" do
      expect(described_class.new(pending_request, user: employee)).not_to be_allowed_to(:deny?)
    end

    it "denies denying an already denied request" do
      expect(described_class.new(denied_request, user: manager)).not_to be_allowed_to(:deny?)
    end
  end

  describe "relation_scope" do
    let!(:employee_request) { create(:time_off_request, user: employee) }
    let!(:other_employee_request) { create(:time_off_request, user: other_employee, start_date: Date.tomorrow + 5.days, end_date: Date.tomorrow + 7.days) }
    let!(:manager_request) { create(:time_off_request, user: manager, start_date: Date.tomorrow + 10.days, end_date: Date.tomorrow + 12.days) }
    let!(:foreign_request_record) { create(:time_off_request, user: foreign_employee) }

    it "returns only the employee's own requests for an employee" do
      scope = described_class.new(TimeOffRequest, user: employee)
                             .apply_scope(TimeOffRequest.all, type: :active_record_relation)

      expect(scope).to contain_exactly(employee_request)
    end

    it "returns the manager's own requests and direct reports for a manager" do
      scope = described_class.new(TimeOffRequest, user: manager)
                             .apply_scope(TimeOffRequest.all, type: :active_record_relation)

      expect(scope).to contain_exactly(manager_request, employee_request)
    end

    it "does not include requests from employees managed by a different manager" do
      scope = described_class.new(TimeOffRequest, user: manager)
                             .apply_scope(TimeOffRequest.all, type: :active_record_relation)

      expect(scope).not_to include(other_employee_request)
    end

    it "returns all company requests for an admin" do
      scope = described_class.new(TimeOffRequest, user: admin)
                             .apply_scope(TimeOffRequest.all, type: :active_record_relation)

      expect(scope).to contain_exactly(employee_request, other_employee_request, manager_request)
    end

    it "never includes requests from another company" do
      [employee, manager, admin].each do |u|
        scope = described_class.new(TimeOffRequest, user: u)
                               .apply_scope(TimeOffRequest.all, type: :active_record_relation)

        expect(scope).not_to include(foreign_request_record)
      end
    end
  end
end
