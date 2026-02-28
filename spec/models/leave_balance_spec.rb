require 'rails_helper'

RSpec.describe LeaveBalance, type: :model do
  describe "validations" do
    subject { build(:leave_balance) }

    it { is_expected.to be_valid }

    it "requires leave_type" do
      subject.leave_type = nil
      expect(subject).not_to be_valid
    end

    it "requires year" do
      subject.year = nil
      expect(subject).not_to be_valid
    end

    it "enforces uniqueness of leave_type per user per year" do
      existing = create(:leave_balance, leave_type: :vacation, year: 2026)
      dup = build(:leave_balance, user: existing.user, leave_type: :vacation, year: 2026)
      expect(dup).not_to be_valid
      expect(dup.errors[:leave_type]).to be_present
    end

    it "allows same leave_type for different years" do
      existing = create(:leave_balance, leave_type: :vacation, year: 2026)
      different_year = build(:leave_balance, user: existing.user, leave_type: :vacation, year: 2027)
      expect(different_year).to be_valid
    end

    it "does not allow negative total_days" do
      subject.total_days = -1
      expect(subject).not_to be_valid
    end

    it "does not allow negative used_days" do
      subject.used_days = -1
      expect(subject).not_to be_valid
    end
  end

  describe "#remaining_days" do
    it "returns total minus used" do
      balance = build(:leave_balance, total_days: 15, used_days: 5)
      expect(balance.remaining_days).to eq(10)
    end

    it "can be negative when over-used" do
      balance = build(:leave_balance, total_days: 10, used_days: 12)
      expect(balance.remaining_days).to eq(-2)
    end
  end

  describe ".for_user_year" do
    it "auto-creates balances for all leave types with defaults" do
      user = create(:user)
      balances = LeaveBalance.for_user_year(user, 2026)

      expect(balances.length).to eq(3)
      types = balances.map(&:leave_type)
      expect(types).to include("vacation", "sick", "personal")

      vacation = balances.find { |b| b.vacation? }
      expect(vacation.total_days).to eq(15)
      expect(vacation.used_days).to eq(0)
    end

    it "does not overwrite existing balances" do
      user = create(:user)
      create(:leave_balance, user: user, leave_type: :vacation, year: 2026, total_days: 20, used_days: 5)

      balances = LeaveBalance.for_user_year(user, 2026)
      vacation = balances.find { |b| b.vacation? }
      expect(vacation.total_days).to eq(20)
      expect(vacation.used_days).to eq(5)
    end
  end
end
