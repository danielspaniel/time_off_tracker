class TimeOffRequestsController < ApplicationController
  before_action :set_time_off_request, only: %i[ show approve deny ]

  def index
    @time_off_requests = authorized_scope(TimeOffRequest.all)
  end

  def show
    authorize! @time_off_request
  end

  def new
    @time_off_request = current_user.time_off_requests.build
    authorize! @time_off_request
  end

  def create
    @time_off_request = current_user.time_off_requests.build(time_off_request_params)
    authorize! @time_off_request

    if @time_off_request.save
      TimeOffMailer.with(request: @time_off_request).submitted.deliver_later
      redirect_to @time_off_request, notice: "Time off request was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def approve
    authorize! @time_off_request
    
    ActiveRecord::Base.transaction do
      @time_off_request.approved!
      @time_off_request.request_responses.create!(
        user: current_user,
        status: :approved,
        comment: params[:comment].presence || "Approved"
      )
    end
    
    TimeOffMailer.with(request: @time_off_request).status_update.deliver_later
    redirect_to @time_off_request, notice: "Request approved."
  end

  def deny
    authorize! @time_off_request
    
    ActiveRecord::Base.transaction do
      @time_off_request.denied!
      @time_off_request.request_responses.create!(
        user: current_user,
        status: :denied,
        comment: params[:comment]
      )
    end
    
    TimeOffMailer.with(request: @time_off_request).status_update.deliver_later
    redirect_to @time_off_request, alert: "Request denied."
  end

  private

  def set_time_off_request
    @time_off_request = TimeOffRequest.find(params[:id])
  end

  def time_off_request_params
    params.require(:time_off_request).permit(:start_date, :end_date, :leave_type, :reason)
  end
end
