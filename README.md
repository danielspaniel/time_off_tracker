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

### With coverage report

SimpleCov runs automatically. After the test suite finishes, open `coverage/index.html` in a browser.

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


- Where AI-assisted coding was most useful
  All over the place, from setup to testing to fixing and suggesting / planning 
   and finding issues like the with_lock for request approvals   

- Trade-offs due to time constraints
  - Finished the core functionality in about 2.5 hours, so I had time to kill
  - I focused on things I wanted to see:
  - like the calendar + year view 
  - date range picker
  - paper trail for edit history and approval timeline
  - company concept
  - reports / just for fun to see how it would look. could be better. 
    
- Future improvements
 - api for create / update requests
 - adding vacation time every month with monthly recurring task
 - filter calendar by leave type, status, etc
 - set up rules for when requests can be submitted or when leave can be taken
   - like no more than 8 days off per team during peak season
 - better reports page
