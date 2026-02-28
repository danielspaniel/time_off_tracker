require 'rails_helper'

RSpec.describe CompanyDate, type: :model do
  describe "validations" do
    subject { build(:company_date) }

    it { is_expected.to be_valid }

    it "requires date" do
      subject.date = nil
      expect(subject).not_to be_valid
    end

    it "requires name" do
      subject.name = nil
      expect(subject).not_to be_valid
    end

    it "requires date_type" do
      subject.date_type = nil
      expect(subject).not_to be_valid
    end

    it "enforces uniqueness of date per company and date_type" do
      existing = create(:company_date, :holiday, date: Date.new(2026, 12, 25))
      dup = build(:company_date, company: existing.company, date_type: :holiday, date: Date.new(2026, 12, 25))
      expect(dup).not_to be_valid
    end

    it "allows same date with different date_types" do
      existing = create(:company_date, :holiday, date: Date.new(2026, 12, 25))
      different_type = build(:company_date, company: existing.company, date_type: :blackout, date: Date.new(2026, 12, 25))
      expect(different_type).to be_valid
    end
  end

  describe "scopes" do
    let!(:company) { create(:company) }
    let!(:holiday) { create(:company_date, :holiday, company: company, date: Date.new(2026, 7, 4)) }
    let!(:blackout) { create(:company_date, :blackout, company: company, date: Date.new(2026, 12, 31)) }

    it ".holidays returns only holidays" do
      expect(CompanyDate.holidays).to include(holiday)
      expect(CompanyDate.holidays).not_to include(blackout)
    end

    it ".blackouts returns only blackouts" do
      expect(CompanyDate.blackouts).to include(blackout)
      expect(CompanyDate.blackouts).not_to include(holiday)
    end

    it ".for_range filters by date range" do
      expect(CompanyDate.for_range(Date.new(2026, 7, 1), Date.new(2026, 7, 31))).to include(holiday)
      expect(CompanyDate.for_range(Date.new(2026, 7, 1), Date.new(2026, 7, 31))).not_to include(blackout)
    end
  end
end
