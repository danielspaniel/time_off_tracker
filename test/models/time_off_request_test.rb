require "test_helper"

class TimeOffRequestTest < ActiveSupport::TestCase
  describe "validations" do
    it "is valid with valid attributes" do
      user = create(:user)
      request = build(:time_off_request, user: user)
      assert request.valid?
    end

    it "is invalid without a start_date" do
      request = build(:time_off_request, start_date: nil)
      refute request.valid?
      assert_includes request.errors[:start_date], "can't be blank"
    end

    it "is invalid without an end_date" do
      request = build(:time_off_request, end_date: nil)
      refute request.valid?
      assert_includes request.errors[:end_date], "can't be blank"
    end

    it "is invalid without a leave_type" do
      request = build(:time_off_request, leave_type: nil)
      refute request.valid?
      assert_includes request.errors[:leave_type], "can't be blank"
    end
  end

  describe "start_date_cannot_be_in_the_past" do
    it "is invalid if start_date is in the past on create" do
      request = build(:time_off_request, start_date: Date.current - 1.day, end_date: Date.current)
      refute request.valid?
      assert_includes request.errors[:start_date], "can't be in the past"
    end

    it "is valid if start_date is today" do
      request = build(:time_off_request, start_date: Date.current, end_date: Date.current + 1.day)
      assert request.valid?
    end

    it "is valid if start_date is in the future" do
      request = build(:time_off_request, start_date: Date.tomorrow, end_date: Date.tomorrow + 2.days)
      assert request.valid?
    end

    it "does not validate start_date on update" do
      request = create(:time_off_request, start_date: Date.tomorrow, end_date: Date.tomorrow + 2.days)
      travel_to(Date.tomorrow + 3.days) do
        request.reason = "Updated reason"
        assert request.valid?
      end
    end
  end

  describe "associations" do
    it "belongs to a user" do
      user = create(:user)
      request = create(:time_off_request, user: user)
      assert_equal user, request.user
    end

    it "has many request_responses" do
      company = create(:company)
      manager = create(:user, role: :manager, company: company)
      employee = create(:user, role: :employee, company: company, manager: manager)
      request = create(:time_off_request, user: employee)
      create(:request_response, time_off_request: request, user: manager, status: :approved)
      assert_equal 1, request.request_responses.count
    end
  end

  describe "enums" do
    it "defines status enum with pending, approved, denied" do
      request = build(:time_off_request, status: :pending)
      assert request.pending?

      request.status = :approved
      assert request.approved?

      request.status = :denied
      assert request.denied?
    end

    it "defines leave_type enum with vacation, sick, personal" do
      request = build(:time_off_request, leave_type: :vacation)
      assert request.vacation?

      request.leave_type = :sick
      assert request.sick?

      request.leave_type = :personal
      assert request.personal?
    end
  end

  describe "soft delete (discard)" do
    it "can be discarded" do
      request = create(:time_off_request)
      request.discard
      assert request.discarded?
    end

    it "is excluded from kept scope after discard" do
      request = create(:time_off_request)
      request.discard
      refute_includes TimeOffRequest.kept, request
    end
  end

  describe "no_overlapping_requests" do
    setup do
      @user = create(:user)
    end

    it "is invalid when fully overlapping a pending request" do
      create(:time_off_request, user: @user, start_date: Date.tomorrow, end_date: Date.tomorrow + 4.days, status: :pending)
      overlapping = build(:time_off_request, user: @user, start_date: Date.tomorrow + 1.day, end_date: Date.tomorrow + 3.days)
      refute overlapping.valid?
      assert_includes overlapping.errors[:base], "overlaps with an existing time off request"
    end

    it "is invalid when partially overlapping an approved request" do
      create(:time_off_request, user: @user, start_date: Date.tomorrow, end_date: Date.tomorrow + 4.days, status: :approved)
      overlapping = build(:time_off_request, user: @user, start_date: Date.tomorrow + 3.days, end_date: Date.tomorrow + 7.days)
      refute overlapping.valid?
      assert_includes overlapping.errors[:base], "overlaps with an existing time off request"
    end

    it "is invalid when wrapping around an existing request" do
      create(:time_off_request, user: @user, start_date: Date.tomorrow + 2.days, end_date: Date.tomorrow + 4.days, status: :pending)
      overlapping = build(:time_off_request, user: @user, start_date: Date.tomorrow, end_date: Date.tomorrow + 6.days)
      refute overlapping.valid?
      assert_includes overlapping.errors[:base], "overlaps with an existing time off request"
    end

    it "is invalid with single-day overlap" do
      create(:time_off_request, user: @user, start_date: Date.tomorrow, end_date: Date.tomorrow + 2.days, status: :pending)
      overlapping = build(:time_off_request, user: @user, start_date: Date.tomorrow + 2.days, end_date: Date.tomorrow + 5.days)
      refute overlapping.valid?
      assert_includes overlapping.errors[:base], "overlaps with an existing time off request"
    end

    it "is valid when there is no overlap" do
      create(:time_off_request, user: @user, start_date: Date.tomorrow, end_date: Date.tomorrow + 2.days, status: :pending)
      non_overlapping = build(:time_off_request, user: @user, start_date: Date.tomorrow + 3.days, end_date: Date.tomorrow + 5.days)
      assert non_overlapping.valid?
    end

    it "is valid for a different user" do
      other_user = create(:user)
      create(:time_off_request, user: @user, start_date: Date.tomorrow, end_date: Date.tomorrow + 4.days)
      request = build(:time_off_request, user: other_user, start_date: Date.tomorrow, end_date: Date.tomorrow + 4.days)
      assert request.valid?
    end

    it "is valid when existing request is denied" do
      create(:time_off_request, user: @user, start_date: Date.tomorrow, end_date: Date.tomorrow + 4.days, status: :denied)
      request = build(:time_off_request, user: @user, start_date: Date.tomorrow, end_date: Date.tomorrow + 4.days)
      assert request.valid?
    end

    it "is valid when existing request is cancelled (discarded)" do
      existing = create(:time_off_request, user: @user, start_date: Date.tomorrow, end_date: Date.tomorrow + 4.days)
      existing.discard
      request = build(:time_off_request, user: @user, start_date: Date.tomorrow, end_date: Date.tomorrow + 4.days)
      assert request.valid?
    end

    it "does not conflict with itself on update" do
      request = create(:time_off_request, user: @user, start_date: Date.tomorrow, end_date: Date.tomorrow + 4.days)
      request.reason = "Updated reason"
      assert request.valid?
    end
  end

  describe "business rule methods" do
    it "editable? is true for pending" do
      assert build(:time_off_request, status: :pending).editable?
    end

    it "editable? is true for denied" do
      assert build(:time_off_request, status: :denied).editable?
    end

    it "editable? is false for approved" do
      refute build(:time_off_request, status: :approved).editable?
    end

    it "cancellable? is true for pending" do
      assert build(:time_off_request, status: :pending).cancellable?
    end

    it "cancellable? is false for approved" do
      refute build(:time_off_request, status: :approved).cancellable?
    end

    it "cancellable? is false for denied" do
      refute build(:time_off_request, status: :denied).cancellable?
    end

    it "approvable? is true for pending" do
      assert build(:time_off_request, status: :pending).approvable?
    end

    it "approvable? is false for approved" do
      refute build(:time_off_request, status: :approved).approvable?
    end

    it "deniable? is true for pending" do
      assert build(:time_off_request, status: :pending).deniable?
    end

    it "deniable? is false for denied" do
      refute build(:time_off_request, status: :denied).deniable?
    end

    it "editable? is false for discarded request" do
      request = create(:time_off_request, status: :pending)
      request.discard
      refute request.editable?
    end

    it "cancellable? is false for discarded request" do
      request = create(:time_off_request, status: :pending)
      request.discard
      refute request.cancellable?
    end

    it "approvable? is false for discarded request" do
      request = create(:time_off_request, status: :pending)
      request.discard
      refute request.approvable?
    end

    it "deniable? is false for discarded request" do
      request = create(:time_off_request, status: :pending)
      request.discard
      refute request.deniable?
    end
  end

  describe "end_date_after_start_date" do
    it "is invalid if end_date is before start_date" do
      request = build(:time_off_request, start_date: Date.tomorrow + 3.days, end_date: Date.tomorrow)
      refute request.valid?
      assert_includes request.errors[:end_date], "must be after or equal to the start date"
    end

    it "is valid if end_date equals start_date" do
      request = build(:time_off_request, start_date: Date.tomorrow, end_date: Date.tomorrow)
      assert request.valid?
    end
  end
end
