require "test_helper"

class LeaveBalanceTest < ActiveSupport::TestCase
  describe "validations" do
    it "is valid with valid attributes" do
      balance = build(:leave_balance)
      assert balance.valid?
    end

    it "is invalid without a leave_type" do
      balance = build(:leave_balance, leave_type: nil)
      refute balance.valid?
      assert_includes balance.errors[:leave_type], "can't be blank"
    end

    it "is invalid without a year" do
      balance = build(:leave_balance, year: nil)
      refute balance.valid?
      assert_includes balance.errors[:year], "can't be blank"
    end

    it "enforces uniqueness per user, leave_type, and year" do
      user = create(:user)
      create(:leave_balance, user: user, leave_type: :vacation, year: 2026)
      duplicate = build(:leave_balance, user: user, leave_type: :vacation, year: 2026)
      refute duplicate.valid?
      assert_includes duplicate.errors[:leave_type], "has already been taken"
    end

    it "allows different years for the same user and leave_type" do
      user = create(:user)
      create(:leave_balance, user: user, leave_type: :vacation, year: 2025)
      balance = build(:leave_balance, user: user, leave_type: :vacation, year: 2026)
      assert balance.valid?
    end

    it "does not allow negative total_days" do
      balance = build(:leave_balance, total_days: -1)
      refute balance.valid?
      assert balance.errors[:total_days].present?
    end

    it "does not allow negative used_days" do
      balance = build(:leave_balance, used_days: -1)
      refute balance.valid?
      assert balance.errors[:used_days].present?
    end
  end

  describe "#remaining_days" do
    it "returns total_days minus used_days" do
      balance = build(:leave_balance, total_days: 15, used_days: 5)
      assert_equal 10, balance.remaining_days
    end

    it "can be negative when used_days exceeds total_days" do
      balance = build(:leave_balance, total_days: 5, used_days: 8)
      assert_equal(-3, balance.remaining_days)
    end
  end

  describe ".for_user_year" do
    it "auto-creates all leave types with defaults" do
      user = create(:user)
      balances = LeaveBalance.for_user_year(user, 2026)
      assert_equal 3, balances.size

      types = balances.map(&:leave_type)
      assert_includes types, "vacation"
      assert_includes types, "sick"
      assert_includes types, "personal"

      vacation = balances.find { |b| b.vacation? }
      assert_equal 15, vacation.total_days

      sick = balances.find { |b| b.sick? }
      assert_equal 10, sick.total_days

      personal = balances.find { |b| b.personal? }
      assert_equal 5, personal.total_days
    end

    it "does not overwrite existing balances" do
      user = create(:user)
      existing = create(:leave_balance, user: user, leave_type: :vacation, year: 2026, total_days: 20, used_days: 3)
      balances = LeaveBalance.for_user_year(user, 2026)

      vacation = balances.find { |b| b.vacation? }
      assert_equal existing.id, vacation.id
      assert_equal 20, vacation.total_days
      assert_equal 3, vacation.used_days
    end
  end
end
