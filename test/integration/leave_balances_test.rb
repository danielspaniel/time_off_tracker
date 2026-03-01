require "test_helper"

class LeaveBalancesTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  before do
    @company = create(:company)
    @admin = create(:user, company: @company, role: :admin, first_name: "Adm", last_name: "Bal")
    @manager = create(:user, company: @company, role: :manager, first_name: "Mgr", last_name: "Bal")
    @employee = create(:user, company: @company, role: :employee, manager: @manager, first_name: "Emp", last_name: "Bal")
  end

  describe "admin access" do
    it "lists all users with balances" do
      sign_in @admin
      get leave_balances_path
      assert_response :success
      assert_includes response.body, @employee.full_name
      assert_includes response.body, @manager.full_name
    end

    it "shows edit form" do
      balance = @employee.leave_balances.find_by!(leave_type: :vacation, year: Date.current.year)
      sign_in @admin
      get edit_leave_balance_path(balance)
      assert_response :success
    end

    it "updates balance" do
      balance = @employee.leave_balances.find_by!(leave_type: :vacation, year: Date.current.year)
      sign_in @admin
      patch leave_balance_path(balance), params: {
        leave_balance: { total_days: 20, used_days: 3 }
      }
      assert_redirected_to leave_balances_path(year: balance.year)
      balance.reload
      assert_equal 20, balance.total_days
      assert_equal 3, balance.used_days
    end
  end

  describe "manager access" do
    it "redirects unauthorized" do
      sign_in @manager
      get leave_balances_path
      assert_redirected_to root_path
    end
  end

  describe "employee access" do
    it "redirects unauthorized" do
      sign_in @employee
      get leave_balances_path
      assert_redirected_to root_path
    end
  end

  describe "balance deduction on approval" do
    it "deducts business days when approved" do
      balance = @employee.leave_balances.find_by!(leave_type: :vacation, year: Date.current.year)
      balance.update!(used_days: 0)
      start_date = find_next_monday
      end_date = start_date + 4.days # Mon-Fri = 5 business days
      time_off_request = create(:time_off_request, user: @employee, leave_type: :vacation,
                                start_date: start_date, end_date: end_date)
      sign_in @manager
      perform_enqueued_jobs do
        patch approve_time_off_request_path(time_off_request)
      end
      assert_equal "approved", time_off_request.reload.status
      assert_equal 5, balance.reload.used_days
    end
  end

  describe "balance credit on cancellation" do
    it "blocks cancellation of approved request" do
      start_date = find_next_monday
      end_date = start_date + 4.days
      balance = @employee.leave_balances.find_by!(leave_type: :vacation, year: Date.current.year)
      balance.update!(used_days: 5)
      time_off_request = create(:time_off_request, user: @employee, leave_type: :vacation,
                                start_date: start_date, end_date: end_date, status: :approved)
      sign_in @employee
      delete time_off_request_path(time_off_request)
      assert_redirected_to root_path
      assert_equal 5, balance.reload.used_days
    end

    it "does not credit balance for pending cancellation" do
      balance = @employee.leave_balances.find_by!(leave_type: :vacation, year: Date.current.year)
      balance.update!(used_days: 3)
      time_off_request = create(:time_off_request, user: @employee, leave_type: :vacation, status: :pending)
      sign_in @employee
      delete time_off_request_path(time_off_request)
      assert_equal 3, balance.reload.used_days
    end
  end

  describe "balance overflow" do
    it "approval works even when used_days exceeds total_days" do
      balance = @employee.leave_balances.find_by!(leave_type: :vacation, year: Date.current.year)
      balance.update!(total_days: 5, used_days: 5)
      time_off_request = create(:time_off_request, user: @employee, leave_type: :vacation)
      sign_in @manager
      perform_enqueued_jobs do
        patch approve_time_off_request_path(time_off_request)
      end
      assert_equal "approved", time_off_request.reload.status
      assert balance.reload.used_days > balance.total_days
    end
  end

  describe "no double balance deduction on re-approval attempt" do
    it "does not deduct again when already approved" do
      balance = @employee.leave_balances.find_by!(leave_type: :vacation, year: Date.current.year)
      balance.update!(used_days: 0)
      time_off_request = create(:time_off_request, user: @employee, leave_type: :vacation)
      sign_in @manager
      perform_enqueued_jobs do
        patch approve_time_off_request_path(time_off_request)
      end
      used_after_first = balance.reload.used_days

      patch approve_time_off_request_path(time_off_request)
      assert_equal used_after_first, balance.reload.used_days
    end
  end

  private

  def find_next_monday
    date = Date.tomorrow
    date += 1.day until date.monday?
    date
  end
end
