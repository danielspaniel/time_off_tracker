require "test_helper"

class BusinessDaysCalculatorTest < ActiveSupport::TestCase
  describe ".call" do
    it "counts weekdays between two dates" do
      # Mon Mar 2 – Fri Mar 6, 2026 → 5 business days
      assert_equal 5, BusinessDaysCalculator.call(Date.new(2026, 3, 2), Date.new(2026, 3, 6))
    end

    it "excludes weekends" do
      # Mon Mar 2 – Sun Mar 8, 2026 → 5 weekdays
      assert_equal 5, BusinessDaysCalculator.call(Date.new(2026, 3, 2), Date.new(2026, 3, 8))
    end

    it "counts a single weekday as 1" do
      assert_equal 1, BusinessDaysCalculator.call(Date.new(2026, 3, 2), Date.new(2026, 3, 2))
    end

    it "returns 0 for a single weekend day" do
      # Sat Mar 7, 2026
      assert_equal 0, BusinessDaysCalculator.call(Date.new(2026, 3, 7), Date.new(2026, 3, 7))
    end

    it "returns 0 when end_date is before start_date" do
      assert_equal 0, BusinessDaysCalculator.call(Date.new(2026, 3, 6), Date.new(2026, 3, 2))
    end

    it "returns 0 for nil dates" do
      assert_equal 0, BusinessDaysCalculator.call(nil, nil)
    end

    it "excludes holidays" do
      holidays = [ Date.new(2026, 3, 4) ] # Wednesday
      assert_equal 4, BusinessDaysCalculator.call(Date.new(2026, 3, 2), Date.new(2026, 3, 6), holidays: holidays)
    end

    it "does not double-count a holiday that falls on a weekend" do
      holidays = [ Date.new(2026, 3, 7) ] # Saturday
      assert_equal 5, BusinessDaysCalculator.call(Date.new(2026, 3, 2), Date.new(2026, 3, 8), holidays: holidays)
    end
  end
end
