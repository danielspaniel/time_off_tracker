require 'rails_helper'

RSpec.describe BusinessDaysCalculator do
  describe ".call" do
    it "counts weekdays between two dates" do
      # Monday Mar 2 to Friday Mar 6, 2026 = 5 business days
      expect(described_class.call(Date.new(2026, 3, 2), Date.new(2026, 3, 6))).to eq(5)
    end

    it "excludes weekends" do
      # Monday Mar 2 to Sunday Mar 8, 2026 = 5 weekdays (Mon-Fri)
      expect(described_class.call(Date.new(2026, 3, 2), Date.new(2026, 3, 8))).to eq(5)
    end

    it "counts a single weekday" do
      expect(described_class.call(Date.new(2026, 3, 2), Date.new(2026, 3, 2))).to eq(1)
    end

    it "returns 0 for a single weekend day" do
      # Saturday Mar 7, 2026
      expect(described_class.call(Date.new(2026, 3, 7), Date.new(2026, 3, 7))).to eq(0)
    end

    it "returns 0 when end_date is before start_date" do
      expect(described_class.call(Date.new(2026, 3, 6), Date.new(2026, 3, 2))).to eq(0)
    end

    it "returns 0 when dates are nil" do
      expect(described_class.call(nil, nil)).to eq(0)
    end

    it "excludes holidays" do
      holidays = [Date.new(2026, 3, 4)] # Wednesday
      # Mon-Fri minus Wednesday = 4
      expect(described_class.call(Date.new(2026, 3, 2), Date.new(2026, 3, 6), holidays: holidays)).to eq(4)
    end

    it "does not double-count a holiday that falls on a weekend" do
      holidays = [Date.new(2026, 3, 7)] # Saturday
      # Mon-Sun: 5 weekdays, holiday on Sat is already excluded
      expect(described_class.call(Date.new(2026, 3, 2), Date.new(2026, 3, 8), holidays: holidays)).to eq(5)
    end
  end
end
