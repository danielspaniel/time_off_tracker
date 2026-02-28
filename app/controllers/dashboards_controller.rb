class DashboardsController < ApplicationController
  def index
    authorize! TimeOffRequest, to: :index?
    scoped_requests = authorized_scope(TimeOffRequest.kept)
    @my_requests = scoped_requests.where(user_id: current_user.id).order(created_at: :desc).limit(5)
    @leave_balances = LeaveBalance.for_user_year(current_user, Date.current.year)

    if current_user.admin?
      @requests_to_review = scoped_requests.pending.order(created_at: :asc)
    elsif current_user.manager?
      @requests_to_review = scoped_requests.joins(:user)
                                           .where(users: { manager_id: current_user.id })
                                           .pending
                                           .order(created_at: :asc)
    end
  end
end
