module TimeOffRequests
  class ApproveService
    def initialize(time_off_request, current_user, comment)
      @time_off_request = time_off_request
      @current_user = current_user
      @comment = comment
    end

    def call
      @time_off_request.with_lock do
        return false unless @time_off_request.pending?

        @time_off_request.approved!
        @time_off_request.request_responses.create!(
          user: @current_user,
          status: :approved,
          comment: @comment.presence || "Approved"
        )
        deduct_balance!
      end

      TimeOffMailer.with(request: @time_off_request).status_update.deliver_later
      true
    rescue ActiveRecord::RecordInvalid => e
      @time_off_request.errors.add(:base, e.message) if @time_off_request.errors.empty?
      false
    end

    private

    def deduct_balance!
      holidays = company_holidays
      days = BusinessDaysCalculator.call(
        @time_off_request.start_date,
        @time_off_request.end_date,
        holidays: holidays
      )
      return if days.zero?

      balance = LeaveBalance.find_or_create_by!(
        user: @time_off_request.user,
        leave_type: @time_off_request.leave_type,
        year: @time_off_request.start_date.year
      ) { |lb| lb.total_days = LeaveBalance.default_total_days(@time_off_request.leave_type) }

      balance.increment!(:used_days, days)
    end

    def company_holidays
      return [] unless defined?(CompanyDate)

      CompanyDate.where(company: @time_off_request.user.company)
                 .holidays
                 .where(date: @time_off_request.start_date..@time_off_request.end_date)
                 .pluck(:date)
    end
  end
end
