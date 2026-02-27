# Preview all emails at http://localhost:3000/rails/mailers/time_off_mailer_mailer
class TimeOffMailerPreview < ActionMailer::Preview

  # Preview this email at http://localhost:3000/rails/mailers/time_off_mailer_mailer/status_update
  def status_update
    TimeOffMailer.status_update
  end

  # Preview this email at http://localhost:3000/rails/mailers/time_off_mailer_mailer/submitted
  def submitted
    TimeOffMailer.submitted
  end

end
