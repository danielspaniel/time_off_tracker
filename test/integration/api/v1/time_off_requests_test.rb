require "test_helper"

class Api::V1::TimeOffRequestsTest < ActionDispatch::IntegrationTest
  before do
    @company = create(:company)
    @employee = create(:user, company: @company, role: :employee)
    @request1 = create(:time_off_request, user: @employee, reason: "API test vacation")

    @other_company = create(:company)
    @other_employee = create(:user, company: @other_company, role: :employee)
    @other_request = create(:time_off_request, user: @other_employee,
                            start_date: Date.tomorrow + 10.days, end_date: Date.tomorrow + 12.days)
  end

  describe "GET /api/v1/time_off_requests" do
    it "returns company requests only" do
      get api_v1_time_off_requests_path, headers: auth_headers(@company)
      assert_response :success
      body = JSON.parse(response.body)
      ids = body.dig("data")&.map { |d| d["id"].to_i } || []
      assert_includes ids, @request1.id
      refute_includes ids, @other_request.id
    end

    it "excludes soft-deleted requests" do
      deleted = create(:time_off_request, user: @employee,
                       start_date: Date.tomorrow + 15.days, end_date: Date.tomorrow + 17.days)
      deleted.discard
      get api_v1_time_off_requests_path, headers: auth_headers(@company)
      assert_response :success
      body = JSON.parse(response.body)
      ids = body.dig("data")&.map { |d| d["id"].to_i } || []
      refute_includes ids, deleted.id
    end

    it "returns 401 for invalid key" do
      get api_v1_time_off_requests_path, headers: { "Authorization" => "Bearer invalid_key" }
      assert_response :unauthorized
    end

    it "returns 401 for missing header" do
      get api_v1_time_off_requests_path
      assert_response :unauthorized
    end
  end

  describe "GET /api/v1/time_off_requests/:id" do
    it "returns request details" do
      get api_v1_time_off_request_path(@request1), headers: auth_headers(@company)
      assert_response :success
      body = JSON.parse(response.body)
      assert_equal @request1.id, body.dig("data", "id").to_i
    end

    it "returns 404 for other company request" do
      get api_v1_time_off_request_path(@other_request), headers: auth_headers(@company)
      assert_response :not_found
    end

    it "returns 404 for nonexistent request" do
      get api_v1_time_off_request_path(id: 999999), headers: auth_headers(@company)
      assert_response :not_found
    end

    it "returns 404 for soft-deleted request" do
      deleted = create(:time_off_request, user: @employee,
                       start_date: Date.tomorrow + 20.days, end_date: Date.tomorrow + 22.days)
      deleted.discard
      get api_v1_time_off_request_path(deleted), headers: auth_headers(@company)
      assert_response :not_found
    end
  end

  private

  def auth_headers(company)
    { "Authorization" => "Bearer #{company.api_key}" }
  end
end
