module TimeOffRequests
  class UpdateService
    def initialize(time_off_request, current_user, params)
      @time_off_request = time_off_request
      @current_user = current_user
      @params = params
    end

    def call
      was_denied = @time_off_request.denied?
      update_params = @params.to_h.symbolize_keys
      update_params[:status] = 'pending' if was_denied

      ActiveRecord::Base.transaction do
        return false unless @time_off_request.update(update_params)
      end

      changes = @time_off_request.versions.last&.changeset
                  &.reject { |k, _| k.to_s.in?(%w[status updated_at]) } || {}
      TimeOffMailer.with(request: @time_off_request, changes: changes).submitted.deliver_later
      true
    end
  end
end
