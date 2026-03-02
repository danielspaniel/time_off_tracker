class CompanyDatesController < ApplicationController
  before_action :require_admin!
  before_action :set_company_date, only: [ :edit, :update, :destroy ]

  def index
    @company_dates = current_user.company.company_dates.order(date: :asc)
    @holidays = @company_dates.holidays
    @blackouts = @company_dates.blackouts
  end

  def new
    @company_date = current_user.company.company_dates.build
  end

  def create
    @company_date = current_user.company.company_dates.build(company_date_params)

    if @company_date.save
      redirect_to company_dates_path, notice: "#{@company_date.date_type.capitalize} date added."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @company_date.update(company_date_params)
      redirect_to company_dates_path, notice: "Date updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @company_date.destroy
    redirect_to company_dates_path, notice: "Date removed."
  end

  private

  def require_admin!
    redirect_to root_path, alert: "You are not authorized to perform this action." unless current_user.admin?
  end

  def set_company_date
    @company_date = current_user.company.company_dates.find(params[:id])
  end

  def company_date_params
    params.require(:company_date).permit(:date, :name, :date_type)
  end
end
