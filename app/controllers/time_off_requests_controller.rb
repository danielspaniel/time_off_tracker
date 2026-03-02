class TimeOffRequestsController < ApplicationController
  before_action :set_time_off_request, only: %i[ show edit update approve deny destroy ]

  def index
    @include_cancelled = params[:include_cancelled] == "true"
    base_scope = @include_cancelled ? TimeOffRequest.all : TimeOffRequest.kept
    scoped_requests = authorized_scope(base_scope)
    @owner_filter = resolved_owner_filter
    @pagy, @time_off_requests = pagy(
      apply_owner_filter(scoped_requests).includes(:user).order(created_at: :desc)
    )
  end

  def show
    authorize! @time_off_request
    responses = @time_off_request.request_responses.includes(:user)
    versions = @time_off_request.versions.where(event: "update")
    @timeline_events = (responses + versions).sort_by(&:created_at)

    whodunnit_ids = versions.map(&:whodunnit).compact.uniq
    @whodunnit_users = User.where(id: whodunnit_ids).index_by { |u| u.id.to_s }
  end

  def new
    @time_off_request = current_user.time_off_requests.build
    authorize! @time_off_request
    load_form_data
  end

  def create
    @time_off_request = current_user.time_off_requests.build(time_off_request_params)
    authorize! @time_off_request

    if @time_off_request.save
      TimeOffMailer.with(request: @time_off_request).submitted.deliver_later
      redirect_to @time_off_request, notice: "Time off request was successfully created."
    else
      load_form_data
      render :new, status: :unprocessable_content
    end
  end

  def edit
    authorize! @time_off_request
    return redirect_to root_path, alert: "This request can no longer be edited." unless @time_off_request.editable?
    load_form_data
  end

  def update
    authorize! @time_off_request
    return redirect_to root_path, alert: "This request can no longer be edited." unless @time_off_request.editable?

    if TimeOffRequests::UpdateService.new(@time_off_request, current_user, time_off_request_params).call
      redirect_to @time_off_request, notice: "Time off request was successfully updated."
    else
      load_form_data
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    authorize! @time_off_request
    return redirect_to root_path, alert: "This request cannot be cancelled." unless @time_off_request.cancellable?
    credit_balance_if_approved!(@time_off_request)
    @time_off_request.discard
    redirect_to time_off_requests_url, notice: "Time off request was successfully cancelled."
  end

  def team_availability
    start_date = params[:start_date].presence && Date.parse(params[:start_date])
    end_date = params[:end_date].presence && Date.parse(params[:end_date])

    if start_date.blank? || end_date.blank?
      render json: [] and return
    end

    teammates = authorized_scope(TimeOffRequest.kept)
                  .where.not(user_id: current_user.id)
                  .where.not(status: :denied)
                  .where("start_date <= ? AND end_date >= ?", end_date, start_date)
                  .includes(:user)

    results = teammates.map do |req|
      {
        name: req.user.full_name,
        leave_type: req.leave_type.capitalize,
        start_date: req.start_date.to_s,
        end_date: req.end_date.to_s,
        status: req.status.capitalize
      }
    end

    render json: results
  rescue Date::Error
    render json: [], status: :bad_request
  end

  def approve
    authorize! @time_off_request
    return redirect_to @time_off_request, alert: "This request can no longer be approved." unless @time_off_request.approvable?

    if TimeOffRequests::ApproveService.new(@time_off_request, current_user, params[:comment]).call
      redirect_to @time_off_request, notice: "Request approved."
    else
      redirect_to @time_off_request, alert: "Could not approve request."
    end
  end

  def deny
    authorize! @time_off_request
    return redirect_to @time_off_request, alert: "This request can no longer be denied." unless @time_off_request.deniable?

    if TimeOffRequests::DenyService.new(@time_off_request, current_user, params[:comment]).call
      redirect_to @time_off_request, alert: "Request denied."
    else
      redirect_to @time_off_request, alert: "Could not deny request. Make sure to provide a reason."
    end
  end

  private

  def load_form_data
    @leave_balances = LeaveBalance.for_user_year(current_user, Date.current.year).index_by(&:leave_type)
    @blackout_dates = CompanyDate.where(company: current_user.company)
                                 .blackouts
                                 .where("date >= ?", Date.current)
                                 .order(:date)
  end

  def credit_balance_if_approved!(request)
    return unless request.approved?

    holidays = CompanyDate.where(company: request.user.company)
                          .holidays
                          .where(date: request.start_date..request.end_date)
                          .pluck(:date)
    days = BusinessDaysCalculator.call(request.start_date, request.end_date, holidays: holidays)
    return if days.zero?

    balance = LeaveBalance.find_by(
      user: request.user,
      leave_type: request.leave_type,
      year: request.start_date.year
    )
    balance&.decrement!(:used_days, [ days, balance.used_days ].min)
  end

  def set_time_off_request
    @time_off_request = TimeOffRequest.find(params[:id])
  end

  def time_off_request_params
    params.require(:time_off_request).permit(:start_date, :end_date, :leave_type, :reason)
  end

  def resolved_owner_filter
    return "mine" if current_user.employee?

    requested_filter = params[:owner]
    return requested_filter if %w[all mine team].include?(requested_filter)

    current_user.manager? ? "team" : "all"
  end

  def apply_owner_filter(scope)
    case @owner_filter
    when "mine"
      scope.where(user_id: current_user.id)
    when "team"
      team_ids = team_member_ids_for(current_user)
      scope.where(user_id: team_ids)
    else
      scope
    end
  end

  def team_member_ids_for(user)
    return User.where(company_id: user.company_id).where.not(id: user.id).select(:id) if user.admin?
    return user.direct_reports.select(:id) if user.manager?

    [ user.id ]
  end
end
