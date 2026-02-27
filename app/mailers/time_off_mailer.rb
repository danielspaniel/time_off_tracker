class TimeOffMailer < ApplicationMailer
  def status_update
    @request = params[:request]
    @user = @request.user
    
    mail(to: @user.email, subject: "Time Off Request #{@request.status.capitalize}")
  end

  def submitted
    @request = params[:request]
    @user = @request.user
    @manager = @user.manager
    
    if @manager
      mail(to: @manager.email, subject: "New Time Off Request from #{@user.full_name}")
    end
  end
end
