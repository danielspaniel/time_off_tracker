module TimeOffRequests
  class DenyService
    def initialize(time_off_request, current_user, comment)
      @time_off_request = time_off_request
      @current_user = current_user
      @comment = comment
    end

    def call
      return false if @comment.blank?

      @time_off_request.with_lock do
        return false unless @time_off_request.pending?

        @time_off_request.denied!
        @time_off_request.request_responses.create!(
          user: @current_user,
          status: :denied,
          comment: @comment
        )
      end

      TimeOffMailer.with(request: @time_off_request).status_update.deliver_later
      true
    rescue ActiveRecord::RecordInvalid => e
      @time_off_request.errors.add(:base, e.message) if @time_off_request.errors.empty?
      false
    end
  end
end
