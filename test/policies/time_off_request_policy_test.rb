require "test_helper"

class TimeOffRequestPolicyTest < ActiveSupport::TestCase
  setup do
    @company       = create(:company)
    @other_company = create(:company)
    @admin         = create(:user, company: @company, role: :admin)
    @manager       = create(:user, company: @company, role: :manager)
    @other_manager = create(:user, company: @company, role: :manager)
    @employee      = create(:user, company: @company, role: :employee, manager: @manager)
    @other_employee = create(:user, company: @company, role: :employee, manager: @other_manager)
    @foreign_user  = create(:user, company: @other_company, role: :employee)

    @pending_request  = create(:time_off_request, user: @employee, status: :pending)
    @approved_request = create(:time_off_request, user: @employee, status: :approved,
                               start_date: Date.tomorrow + 5.days, end_date: Date.tomorrow + 7.days)
    @denied_request   = create(:time_off_request, user: @employee, status: :denied,
                               start_date: Date.tomorrow + 10.days, end_date: Date.tomorrow + 12.days)
  end

  def policy_for(record, user)
    TimeOffRequestPolicy.new(record, user: user)
  end

  describe "show?" do
    it "allows the owner" do
      assert policy_for(@pending_request, @employee).show?
    end

    it "allows the owner's manager" do
      assert policy_for(@pending_request, @manager).show?
    end

    it "allows an admin in the same company" do
      assert policy_for(@pending_request, @admin).show?
    end

    it "denies another manager" do
      refute policy_for(@pending_request, @other_manager).show?
    end

    it "denies another employee" do
      refute policy_for(@pending_request, @other_employee).show?
    end

    it "denies a user from a different company" do
      refute policy_for(@pending_request, @foreign_user).show?
    end
  end

  describe "update?" do
    it "allows the owner for a pending request" do
      assert policy_for(@pending_request, @employee).update?
    end

    it "allows the owner for a denied request" do
      assert policy_for(@denied_request, @employee).update?
    end

    it "denies the owner for an approved request" do
      refute policy_for(@approved_request, @employee).update?
    end

    it "denies another user" do
      refute policy_for(@pending_request, @other_employee).update?
    end

    it "denies the manager" do
      refute policy_for(@pending_request, @manager).update?
    end

    it "denies a user from a different company" do
      refute policy_for(@pending_request, @foreign_user).update?
    end
  end

  describe "destroy?" do
    it "allows the owner for a pending request" do
      assert policy_for(@pending_request, @employee).destroy?
    end

    it "denies the owner for an approved request" do
      refute policy_for(@approved_request, @employee).destroy?
    end

    it "denies the owner for a denied request" do
      refute policy_for(@denied_request, @employee).destroy?
    end

    it "denies another user" do
      refute policy_for(@pending_request, @other_employee).destroy?
    end
  end

  describe "approve?" do
    it "allows the manager" do
      assert policy_for(@pending_request, @manager).approve?
    end

    it "allows an admin" do
      assert policy_for(@pending_request, @admin).approve?
    end

    it "denies another manager" do
      refute policy_for(@pending_request, @other_manager).approve?
    end

    it "denies self-approval" do
      self_request = create(:time_off_request, user: @manager, status: :pending)
      refute policy_for(self_request, @manager).approve?
    end

    it "denies for already approved requests" do
      refute policy_for(@approved_request, @manager).approve?
    end

    it "denies for already denied requests" do
      refute policy_for(@denied_request, @manager).approve?
    end

    it "denies a user from a different company" do
      refute policy_for(@pending_request, @foreign_user).approve?
    end
  end

  describe "deny?" do
    it "allows the manager" do
      assert policy_for(@pending_request, @manager).deny?
    end

    it "allows an admin" do
      assert policy_for(@pending_request, @admin).deny?
    end

    it "denies another manager" do
      refute policy_for(@pending_request, @other_manager).deny?
    end

    it "denies self-denial" do
      self_request = create(:time_off_request, user: @manager, status: :pending)
      refute policy_for(self_request, @manager).deny?
    end

    it "denies for already denied requests" do
      refute policy_for(@denied_request, @manager).deny?
    end
  end

  describe "relation_scope" do
    setup do
      @employee2 = create(:user, company: @company, role: :employee, manager: @manager)
      @foreign_employee = create(:user, company: @other_company, role: :employee)

      @own_request     = create(:time_off_request, user: @employee,
                                start_date: Date.tomorrow + 20.days, end_date: Date.tomorrow + 22.days)
      @report_request  = create(:time_off_request, user: @employee2,
                                start_date: Date.tomorrow + 5.days, end_date: Date.tomorrow + 7.days)
      @other_request   = create(:time_off_request, user: @other_employee,
                                start_date: Date.tomorrow + 10.days, end_date: Date.tomorrow + 12.days)
      @foreign_request = create(:time_off_request, user: @foreign_employee)
    end

    it "employee sees only their own requests" do
      scope = policy_for(@pending_request, @employee).apply_scope(TimeOffRequest.all, type: :active_record_relation)
      assert_includes scope, @own_request
      refute_includes scope, @report_request
      refute_includes scope, @foreign_request
    end

    it "manager sees own and direct reports' requests" do
      manager_request = create(:time_off_request, user: @manager)
      scope = policy_for(@pending_request, @manager).apply_scope(TimeOffRequest.all, type: :active_record_relation)
      assert_includes scope, manager_request
      assert_includes scope, @own_request
      assert_includes scope, @report_request
      refute_includes scope, @other_request
      refute_includes scope, @foreign_request
    end

    it "admin sees all company requests" do
      scope = policy_for(@pending_request, @admin).apply_scope(TimeOffRequest.all, type: :active_record_relation)
      assert_includes scope, @own_request
      assert_includes scope, @report_request
      assert_includes scope, @other_request
      refute_includes scope, @foreign_request
    end

    it "never returns cross-company requests" do
      scope = policy_for(@pending_request, @admin).apply_scope(TimeOffRequest.all, type: :active_record_relation)
      refute_includes scope, @foreign_request
    end
  end
end
