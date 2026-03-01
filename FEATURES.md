# Features

## Core Request Workflow

### Time Off Requests
- Employees submit requests by selecting a date range, leave type (vacation, sick, personal), and optional reason.
- Requests start in **pending** status and require manager approval.
- Managers can **approve** or **deny** requests with comments.
- Denied requests can be **edited and resubmitted** by the employee, automatically returning to pending status for the manager.
- Requests can be **cancelled** (soft-deleted) by the employee, preserving the audit history.

### Overlap Prevention
- The system prevents employees from creating requests that overlap with their own existing active requests.
- Overlapping date ranges with pending or approved requests are rejected at the model level.

### Email Notifications
- Employees receive an email when they submit a request.
- Employees receive an email when their request is approved or denied, including the manager's comment.

## Role-Based Access Control

Three roles with escalating permissions:

### Employee
- Submit, view, edit, and cancel their own requests.
- View their own leave balances and the team calendar.

### Manager
- Everything an employee can do.
- Approve or deny requests from direct reports.
- View requests from their entire team.
- Access the Reports & Analytics dashboard.

### Admin
- Everything a manager can do, scoped to the entire company.
- Manage leave balance allocations for all employees.
- Manage company holidays and blackout dates.

## Leave Balance Tracking

- Each employee has per-year balances for each leave type with configurable totals:
  - **Vacation**: 15 days/year (default)
  - **Sick**: 10 days/year (default)
  - **Personal**: 5 days/year (default)
- Balances are automatically created with defaults when first accessed.
- When a request is **approved**, the corresponding balance is **deducted** based on business days (weekdays minus company holidays).
- When an approved request is **cancelled**, the balance is **credited back**.
- Balance warnings appear on request forms when remaining days are low. The warning is soft -- managers decide whether to approve requests that exceed the balance.
- Admins can manually adjust any employee's balance totals through the Leave Balances admin page.

## Company Holidays & Blackout Dates

### Holidays
- Admin-managed list of company-wide holidays (e.g., New Year's Day, Independence Day).
- Holidays are excluded from business day calculations, so employees are not charged leave for holidays that fall within their request dates.
- Holidays appear as green background events on the calendar.

### Blackout Dates
- Admin-managed dates when time off is discouraged (e.g., end-of-quarter, product launches).
- Blackout dates appear as a warning on the request form, but employees can still submit requests that overlap them.
- Blackout dates appear as red hatched events on the calendar.

## Team Availability Awareness

- When creating or editing a request, the form dynamically checks for teammates who have overlapping time off.
- Results appear as badges showing each teammate's name, leave type, dates, and request status.
- This helps employees and managers make informed decisions about scheduling.
- The check is live -- it updates automatically as the date range changes.

## Reporting & Analytics Dashboard

Available to managers (team-scoped) and admins (company-wide):

- **Leave Utilization by Type**: Donut chart showing the distribution of approved leave days across vacation, sick, and personal.
- **Requests Over Time**: Line chart showing the volume of submitted requests over the last 12 months.
- **Team Capacity**: Horizontal bar chart showing approved days off per employee for the current month, relative to working days available.
- **Average Approval Time**: Single metric showing the mean hours from request submission to approval/denial decision.
- **Balance Overview**: Table showing remaining vs. total leave days for every team member by leave type, with color-coded warnings for low balances.

## Calendar

- Full-page monthly calendar view using FullCalendar.
- Displays all visible time-off requests as colored events:
  - **Approved**: Solid event bars.
  - **Pending**: Dashed border event bars.
  - **Denied**: Faded, strikethrough event bars.
- Company holidays and blackout dates are displayed as background events.
- Color-coded legend for event types.

## Audit Trail

- Every edit to a request (date changes, leave type changes, reason changes) is tracked via PaperTrail.
- The request detail page shows a **Timeline** with:
  - Approval and denial responses with comments and timestamps.
  - Edit history showing exactly what changed (old value -> new value) and who made the change.
  - Visual vertical connector line linking timeline events.

## Soft Delete

- Cancelled requests are soft-deleted using the Discard gem, preserving history.
- The requests index has a toggle to show/hide cancelled requests.
- Cancelled requests appear in a muted style with a "Cancelled" badge.

## Multi-Tenancy

- The application supports multiple companies, each with their own employees, requests, balances, and company dates.
- Data is scoped by company through policy-based authorization.
- Each company has a unique API key for the read-only JSON API.

## API

- Read-only JSON API at `/api/v1/time_off_requests` for external integrations.
- Authenticated via the company's `X-Api-Key` header.
- API documentation available at `/api-docs` (Rswag/Swagger).

## UX & Design

### Toast Notifications
- Success messages appear as auto-dismissing green toasts (4 seconds) in the top-right corner.
- Error messages appear as persistent red toasts that stay until manually dismissed.
- Uses Bootstrap 5's built-in toast component with a Stimulus controller.

### Leave Type Color Coding
- Colored dots appear next to every leave type label throughout the app:
  - Blue for vacation
  - Red for sick
  - Green for personal
- These colors are consistent across the calendar, tables, forms, and reports.

### Business Days Display
- The request detail page shows the calculated business days (excluding weekends and company holidays) alongside the date range.

### Active Navigation
- The current page is highlighted in the navbar with a white underline and bold text.

### Card Styling
- Cards use subtle shadows instead of heavy borders, with a slight lift effect on hover.

### Table Interactions
- All data tables highlight rows on hover for easier scanning.

### Timeline Design
- A vertical connector line links timeline events on the request detail page.
- Each event has a colored dot indicator matching its type (green for approval, red for denial, blue for edits).

### Empty States
- Pages with no data show an SVG icon and friendly message instead of blank space.

### Date Range Picker
- The new/edit request form uses Flatpickr for a smooth inline date range selection experience.

### Pagination
- The requests index is paginated to keep pages fast regardless of data volume.

### Request Filtering
- Managers and admins can filter the requests index by: All, Mine, or Team.
- A toggle to show/hide cancelled requests.
