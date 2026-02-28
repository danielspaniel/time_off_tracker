class LeaveBalancesController < ApplicationController
  before_action :require_admin!

  def index
    @users = User.where(company: current_user.company).includes(:leave_balances).order(:last_name, :first_name)
    @year = (params[:year] || Date.current.year).to_i
    @users.each { |u| LeaveBalance.for_user_year(u, @year) }
    @users.reload
  end

  def edit
    @balance = LeaveBalance.find(params[:id])
    authorize_balance!(@balance)
  end

  def update
    @balance = LeaveBalance.find(params[:id])
    authorize_balance!(@balance)

    if @balance.update(balance_params)
      redirect_to leave_balances_path(year: @balance.year), notice: "Balance updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def require_admin!
    redirect_to root_path, alert: "You are not authorized to perform this action." unless current_user.admin?
  end

  def authorize_balance!(balance)
    unless balance.user.company_id == current_user.company_id
      redirect_to root_path, alert: "You are not authorized to perform this action."
    end
  end

  def balance_params
    params.require(:leave_balance).permit(:total_days, :used_days)
  end
end
