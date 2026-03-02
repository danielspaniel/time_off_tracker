class Api::V1::TimeOffRequestsController < Api::V1::BaseController
  def index
    requests = TimeOffRequest.kept.joins(:user).where(users: { company_id: current_company.id })
    render json: TimeOffRequestSerializer.new(requests, include: [ :user ]).serializable_hash
  end

  def show
    request = TimeOffRequest.kept.joins(:user).where(users: { company_id: current_company.id }).find(params[:id])
    render json: TimeOffRequestSerializer.new(request, include: [ :user, :request_responses ]).serializable_hash
  rescue ActiveRecord::RecordNotFound
    render json: { error: "Time off request not found" }, status: :not_found
  end
end
