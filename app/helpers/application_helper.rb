module ApplicationHelper
  include Pagy::Frontend

  def format_date(date)
    return "" if date.blank?

    date.strftime("%B %d, %Y")
  end

  def format_date_range(start_date, end_date)
    "#{format_date(start_date)} to #{format_date(end_date)}"
  end

  def nav_link_class(path)
    current_page?(path) ? "nav-link active" : "nav-link"
  end

  def nav_link_active?(*controllers)
    controllers.any? { |c| controller_name == c.to_s }
  end

  def leave_type_dot(leave_type)
    tag.span(class: "leave-dot leave-dot-#{leave_type}")
  end

  LEAVE_TYPE_COLORS = {
    "vacation" => "#0d6efd",
    "sick" => "#dc3545",
    "personal" => "#198754"
  }.freeze

  def leave_type_with_dot(leave_type)
    safe_join([ leave_type_dot(leave_type), leave_type.capitalize ])
  end

  def business_days_for(request)
    holidays = CompanyDate.where(company: request.user.company)
                          .holidays
                          .where(date: request.start_date..request.end_date)
                          .pluck(:date)
    BusinessDaysCalculator.call(request.start_date, request.end_date, holidays: holidays)
  end

  def empty_state_svg(type = :calendar)
    case type
    when :calendar
      '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" fill="currentColor" viewBox="0 0 16 16"><path d="M3.5 0a.5.5 0 0 1 .5.5V1h8V.5a.5.5 0 0 1 1 0V1h1a2 2 0 0 1 2 2v11a2 2 0 0 1-2 2H2a2 2 0 0 1-2-2V3a2 2 0 0 1 2-2h1V.5a.5.5 0 0 1 .5-.5M1 4v10a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1V4z"/></svg>'.html_safe
    when :clipboard
      '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" fill="currentColor" viewBox="0 0 16 16"><path d="M4 1.5H3a2 2 0 0 0-2 2V14a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V3.5a2 2 0 0 0-2-2h-1v1h1a1 1 0 0 1 1 1V14a1 1 0 0 1-1 1H3a1 1 0 0 1-1-1V3.5a1 1 0 0 1 1-1h1z"/><path d="M9.5 1a.5.5 0 0 1 .5.5v1a.5.5 0 0 1-.5.5h-3a.5.5 0 0 1-.5-.5v-1a.5.5 0 0 1 .5-.5zm-3-1A1.5 1.5 0 0 0 5 1.5v1A1.5 1.5 0 0 0 6.5 4h3A1.5 1.5 0 0 0 11 2.5v-1A1.5 1.5 0 0 0 9.5 0z"/></svg>'.html_safe
    when :check
      '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" fill="currentColor" viewBox="0 0 16 16"><path d="M10.97 4.97a.75.75 0 0 1 1.07 1.05l-3.99 4.99a.75.75 0 0 1-1.08.02L4.324 8.384a.75.75 0 1 1 1.06-1.06l2.094 2.093 3.473-4.425z"/><path d="M16 8A8 8 0 1 1 0 8a8 8 0 0 1 16 0m-1 0A7 7 0 1 0 1 8a7 7 0 0 0 14 0"/></svg>'.html_safe
    end
  end
end
