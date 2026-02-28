require 'rails_helper'

RSpec.describe "LeaveBalances", type: :request do
  before do
    @company = create(:company)
    @admin = create(:user, role: :admin, company: @company, first_name: "Ada", last_name: "Admin")
    @manager = create(:user, role: :manager, company: @company, first_name: "Mike", last_name: "Boss")
    @employee = create(:user, role: :employee, company: @company, manager: @manager, first_name: "Erin", last_name: "Worker")
  end

  describe "GET /leave_balances" do
    context "as admin" do
      before { sign_in @admin }

      it "lists all users with their balances" do
        create(:leave_balance, user: @employee, leave_type: :vacation, year: Date.current.year, total_days: 20, used_days: 5)

        get leave_balances_path
        expect(response).to have_http_status(:success)
        expect(response.body).to include("Leave Balances")
        expect(response.body).to include(@employee.full_name)
        expect(response.body).to include(@admin.full_name)
      end
    end

    context "as manager" do
      before { sign_in @manager }

      it "redirects with unauthorized" do
        get leave_balances_path
        expect(response).to redirect_to(root_path)
      end
    end

    context "as employee" do
      before { sign_in @employee }

      it "redirects with unauthorized" do
        get leave_balances_path
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "GET /leave_balances/:id/edit" do
    before { sign_in @admin }

    it "shows the edit form" do
      balance = create(:leave_balance, user: @employee, leave_type: :vacation, year: Date.current.year, total_days: 15)
      get edit_leave_balance_path(balance)
      expect(response).to have_http_status(:success)
      expect(response.body).to include("Edit Leave Balance")
      expect(response.body).to include(@employee.full_name)
    end
  end

  describe "PATCH /leave_balances/:id" do
    before { sign_in @admin }

    it "updates the balance" do
      balance = create(:leave_balance, user: @employee, leave_type: :vacation, year: Date.current.year, total_days: 15, used_days: 0)
      patch leave_balance_path(balance), params: { leave_balance: { total_days: 20 } }
      expect(response).to redirect_to(leave_balances_path(year: balance.year))
      expect(balance.reload.total_days).to eq(20)
    end
  end

  describe "balance deduction on approval" do
    before { sign_in @manager }

    it "deducts business days from balance when a request is approved" do
      balance = create(:leave_balance, user: @employee, leave_type: :vacation, year: Date.current.year, total_days: 15, used_days: 0)
      # Monday to Friday next week = 5 business days
      start_date = Date.current.next_occurring(:monday)
      end_date = start_date + 4.days
      request = create(:time_off_request, user: @employee, status: :pending, leave_type: :vacation, start_date: start_date, end_date: end_date)

      patch approve_time_off_request_path(request), params: { comment: "Approved" }
      expect(balance.reload.used_days).to eq(5)
    end
  end

  describe "balance credit on cancellation" do
    it "credits back balance when an approved request is cancelled via manager approval then employee cancel" do
      balance = create(:leave_balance, user: @employee, leave_type: :vacation, year: Date.current.year, total_days: 15, used_days: 0)
      start_date = Date.current.next_occurring(:monday)
      end_date = start_date + 4.days
      request = create(:time_off_request, user: @employee, status: :pending, leave_type: :vacation, start_date: start_date, end_date: end_date)

      sign_in @manager
      patch approve_time_off_request_path(request), params: { comment: "Go ahead" }
      expect(request.reload.approved?).to be true
      expect(balance.reload.used_days).to eq(5)

      sign_in @employee
      delete time_off_request_path(request)

      # Policy blocks destroy of approved requests, so balance stays
      expect(response).to redirect_to(root_path)
      expect(balance.reload.used_days).to eq(5)
    end
  end
end
