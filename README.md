# Employee Time Off Tracker

A Ruby on Rails application for managing employee time-off requests with role-based workflows, leave balance tracking, and team visibility.

## Prerequisites

- **Ruby** 3.4.2 (see `.ruby-version`)
- **Rails** 8.1
- **PostgreSQL** 14+
- **Chrome** or **Chromium** (for system tests via Cuprite)

## Getting Started

### 1. Install dependencies

```bash
bundle install
```

### 2. Set up the database

```bash
bin/rails db:create db:migrate db:seed
```

The seed data creates a company ("Dunder Mifflin") with four users:

| Role     | Email                    | Password      |
|----------|--------------------------|---------------|
| Admin    | admin@example.com        | password123   |
| Manager  | manager@example.com      | password123   |
| Employee | employee1@example.com    | password123   |
| Employee | employee2@example.com    | password123   |

### 3. Start the server

```bash
bin/rails server
```

Visit [http://localhost:3000](http://localhost:3000) and sign in with any of the seed accounts above.

### 4. Preview emails (development)

Emails are opened in the browser automatically via the `letter_opener` gem. When a request is submitted or its status changes, the email will pop up in a new tab.

## Using the Application

### As an Employee

1. **Dashboard** (root page) shows your leave balances and recent requests.
2. Click **New Request** to submit a time-off request. Pick dates using the date range picker, choose a leave type, and add an optional reason.
3. The form shows your current balances, any upcoming blackout dates, and whether teammates have overlapping time off.
4. View all your requests under **My Requests**. Click **View** on any request to see its full timeline of approvals, denials, and edits.
5. You can **Edit** a pending or denied request (it will be resubmitted for review) or **Cancel** a pending request.

### As a Manager

Everything an employee can do, plus:

1. The dashboard shows **Pending Approvals** for your direct reports.
2. On a request's detail page, you can **Approve** or **Deny** with a comment.
3. The **Reports** page shows leave utilization charts, request trends, team capacity, and average approval time.
4. The **Calendar** shows your entire team's approved and pending time off.

### As an Admin

Everything a manager can do, plus:

1. The **Admin > Leave Balances** page lets you view and edit every employee's leave balance allocation.
2. The **Admin > Holidays & Blackouts** page lets you manage company-wide holidays and blackout dates.
3. Reports and calendar views span the entire company.

### Calendar

All users can access the **Calendar** page, which displays time-off requests on a monthly grid. Company holidays appear as green background events and blackout dates appear as red hatched events.

### API

A read-only JSON API is available at `/api/v1/time_off_requests`. Authenticate by passing the company's API key in the `X-Api-Key` header. API documentation is at `/api-docs`.

## Running Tests

Tests use **Minitest** with the `minitest-spec-rails` gem for describe/it syntax, **FactoryBot** for test data, and **Cuprite** (headless Chrome) for system tests.

### Full test suite

```bash
bin/rails test
```

### By category

```bash
# Model tests
bin/rails test test/models/

# Service tests
bin/rails test test/services/

# Integration tests (controllers)
bin/rails test test/integration/

# Policy tests
bin/rails test test/policies/

# Mailer tests
bin/rails test test/mailers/

# System tests (requires Chrome; runs headless via Cuprite)
bin/rails test:system
```

### Single file

```bash
bin/rails test test/models/time_off_request_test.rb
```

### Single test by line number

```bash
bin/rails test test/models/time_off_request_test.rb:10
```

### With coverage report

SimpleCov runs automatically. After the test suite finishes, open `coverage/index.html` in a browser.

## Project Structure

```
app/
├── controllers/
│   ├── dashboards_controller.rb      # Employee dashboard
│   ├── time_off_requests_controller.rb # CRUD + approve/deny + team availability
│   ├── calendar_controller.rb        # Calendar view + JSON event feed
│   ├── reports_controller.rb         # Analytics dashboard (managers/admins)
│   ├── leave_balances_controller.rb  # Admin balance management
│   ├── company_dates_controller.rb   # Admin holidays & blackout dates
│   └── api/v1/                       # Read-only JSON API
├── models/
│   ├── user.rb                       # Devise auth, roles (employee/manager/admin)
│   ├── company.rb                    # Multi-tenant company
│   ├── time_off_request.rb           # Core request model with soft-delete & audit trail
│   ├── request_response.rb           # Approval/denial responses
│   ├── leave_balance.rb              # Per-user, per-type, per-year balances
│   └── company_date.rb              # Company holidays & blackout dates
├── services/
│   ├── business_days_calculator.rb   # Weekday counting excluding holidays
│   └── time_off_requests/
│       ├── approve_service.rb        # Approval + balance deduction
│       ├── deny_service.rb           # Denial workflow
│       └── update_service.rb         # Edit + resubmit workflow
├── policies/
│   └── time_off_request_policy.rb    # Action Policy authorization rules
├── mailers/
│   └── time_off_mailer.rb           # Submission & status update emails
└── javascript/controllers/
    ├── calendar_controller.js        # FullCalendar Stimulus controller
    ├── date_range_controller.js      # Flatpickr date range picker
    ├── team_availability_controller.js # Live team conflict checker
    └── toast_controller.js           # Bootstrap toast notifications

test/
├── models/                           # Unit tests for ActiveRecord models
├── services/                         # Unit tests for service objects
├── integration/                      # Controller/request tests
├── policies/                         # Authorization policy tests
├── mailers/                          # Mailer tests
├── system/                           # Browser tests (Cuprite/headless Chrome)
└── test_helper.rb                    # Test configuration & shared setup
```

## Key Dependencies

| Gem / Library      | Purpose                                    |
|--------------------|--------------------------------------------|
| devise             | Authentication                             |
| action_policy      | Authorization (role-based policies)        |
| discard            | Soft-delete for cancelled requests         |
| paper_trail        | Audit trail for request edits              |
| pagy               | Pagination                                 |
| chartkick          | Chart helpers for reports                  |
| groupdate          | Time-series grouping for analytics         |
| minitest-spec-rails| describe/it syntax for Minitest            |
| factory_bot_rails  | Test data factories                        |
| capybara + cuprite | System tests with headless Chrome          |
| simplecov          | Code coverage reporting                    |
| FullCalendar       | Interactive calendar (CDN)                 |
| Flatpickr          | Date range picker (CDN)                    |
| Bootstrap 5        | CSS framework & UI components (CDN)        |
