class DashboardsController < ApplicationController
  def index
    @my_requests = current_user.time_off_requests.order(created_at: :desc).limit(5)

    if current_user.admin?
      @requests_to_review = TimeOffRequest.pending.order(created_at: :asc)
    elsif current_user.manager?
      @requests_to_review = TimeOffRequest.joins(:user)
                                          .where(users: { manager_id: current_user.id })
                                          .pending
                                          .order(created_at: :asc)
    end
  end
end
