require "test_helper"

class CompanyDateTest < ActiveSupport::TestCase
  describe "validations" do
    it "is valid with valid attributes" do
      company_date = build(:company_date)
      assert company_date.valid?
    end

    it "is invalid without a date" do
      company_date = build(:company_date, date: nil)
      refute company_date.valid?
      assert_includes company_date.errors[:date], "can't be blank"
    end

    it "is invalid without a name" do
      company_date = build(:company_date, name: nil)
      refute company_date.valid?
      assert_includes company_date.errors[:name], "can't be blank"
    end

    it "is invalid without a date_type" do
      company_date = build(:company_date, date_type: nil)
      refute company_date.valid?
      assert_includes company_date.errors[:date_type], "can't be blank"
    end

    it "enforces uniqueness per company and date_type" do
      company = create(:company)
      target_date = Date.tomorrow + 10.days
      create(:company_date, company: company, date: target_date, date_type: :holiday)
      duplicate = build(:company_date, company: company, date: target_date, date_type: :holiday)
      refute duplicate.valid?
      assert_includes duplicate.errors[:date], "has already been taken"
    end

    it "allows the same date with a different date_type" do
      company = create(:company)
      target_date = Date.tomorrow + 10.days
      create(:company_date, company: company, date: target_date, date_type: :holiday)
      different_type = build(:company_date, company: company, date: target_date, date_type: :blackout)
      assert different_type.valid?
    end
  end

  describe "scopes" do
    it ".holidays returns only holiday records" do
      company = create(:company)
      holiday = create(:company_date, :holiday, company: company, date: Date.tomorrow + 10.days)
      create(:company_date, :blackout, company: company, date: Date.tomorrow + 11.days)
      assert_includes company.company_dates.holidays, holiday
      assert_equal 1, company.company_dates.holidays.count
    end

    it ".blackouts returns only blackout records" do
      company = create(:company)
      create(:company_date, :holiday, company: company, date: Date.tomorrow + 10.days)
      blackout = create(:company_date, :blackout, company: company, date: Date.tomorrow + 11.days)
      assert_includes company.company_dates.blackouts, blackout
      assert_equal 1, company.company_dates.blackouts.count
    end

    it ".for_range returns records within the date range" do
      company = create(:company)
      in_range = create(:company_date, company: company, date: Date.tomorrow + 5.days)
      create(:company_date, company: company, date: Date.tomorrow + 30.days)
      results = company.company_dates.for_range(Date.tomorrow, Date.tomorrow + 10.days)
      assert_includes results, in_range
      assert_equal 1, results.count
    end
  end
end
