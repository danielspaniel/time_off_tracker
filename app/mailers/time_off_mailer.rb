class TimeOffMailer < ApplicationMailer
  def status_update
    @request = params[:request]
    @user = @request.user
    
    mail(to: @user.email, subject: "Time Off Request #{@request.status.capitalize}")
  end

  def submitted
    @request = params[:request]
    @changes = params[:changes] || {}
    @user = @request.user
    @manager = @user.manager
    
    if @manager
      subject = @changes.any? ? "Updated Time Off Request from #{@user.full_name}" : "New Time Off Request from #{@user.full_name}"
      mail(to: @manager.email, subject: subject)
    end
  end
end
