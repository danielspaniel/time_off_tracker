class BusinessDaysCalculator
  def self.call(start_date, end_date, holidays: [])
    return 0 if start_date.blank? || end_date.blank? || end_date < start_date

    holiday_set = holidays.map(&:to_date).to_set

    (start_date..end_date).count do |date|
      date.on_weekday? && !holiday_set.include?(date)
    end
  end
end
