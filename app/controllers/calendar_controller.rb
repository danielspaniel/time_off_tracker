class CalendarController < ApplicationController
  def index
    authorize! TimeOffRequest, to: :index?
  end

  def events
    start_date = Date.iso8601(params[:start].to_s)
    end_date = Date.iso8601(params[:end].to_s)

    requests = authorized_scope(TimeOffRequest.kept)
                 .where("start_date <= ? AND end_date >= ?", end_date, start_date)
                 .includes(:user)

    events = requests.map do |req|
      {
        id: req.id,
        title: "#{status_icon(req)} #{req.user.full_name} - #{req.leave_type.capitalize}",
        start: req.start_date.to_s,
        end: (req.end_date + 1.day).to_s,
        url: time_off_request_path(req),
        color: color_for(req),
        borderColor: border_color_for(req),
        classNames: [ "event-#{req.status}" ],
        display: "block"
      }
    end

    company_dates = current_user.company.company_dates.for_range(start_date, end_date)
    company_dates.each do |cd|
      events << {
        id: "cd-#{cd.id}",
        title: cd.name,
        start: cd.date.to_s,
        end: (cd.date + 1.day).to_s,
        display: "background",
        color: cd.holiday? ? "#d4edda" : "#f8d7da",
        classNames: [ cd.holiday? ? "company-holiday" : "company-blackout" ],
        extendedProps: { dateType: cd.date_type }
      }
    end

    render json: events
  rescue ArgumentError
    render json: { error: "Invalid date range. Use YYYY-MM-DD for start and end." }, status: :bad_request
  end

  private

  LEAVE_COLORS = {
    "vacation" => "#0d6efd",
    "sick" => "#dc3545",
    "personal" => "#198754"
  }.freeze

  def color_for(request)
    base = LEAVE_COLORS[request.leave_type] || "#6c757d"
    return base if request.approved?
    return "#ffffff" if request.pending?

    "#f8f9fa"
  end

  def border_color_for(request)
    LEAVE_COLORS[request.leave_type] || "#6c757d"
  end

  STATUS_ICONS = { "approved" => "\u2713", "pending" => "\u23F3", "denied" => "\u2717" }.freeze

  def status_icon(request)
    STATUS_ICONS[request.status] || ""
  end
end
