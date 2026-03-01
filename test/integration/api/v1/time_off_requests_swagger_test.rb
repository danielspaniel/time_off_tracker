require "test_helper"

class Api::V1::TimeOffRequestsSwaggerTest < ActionDispatch::IntegrationTest
  before do
    @company = create(:company)
    @employee = create(:user, company: @company, role: :employee)
    @request1 = create(:time_off_request, user: @employee, reason: "Swagger test")
  end

  describe "GET /api/v1/time_off_requests" do
    it "returns 200 with data" do
      get api_v1_time_off_requests_path, headers: auth_headers
      assert_response :success
      body = JSON.parse(response.body)
      assert body.key?("data"), "Expected JSON:API data key"
      assert body["data"].is_a?(Array)
      assert body["data"].length >= 1
    end

    it "returns 401 without auth" do
      get api_v1_time_off_requests_path
      assert_response :unauthorized
    end
  end

  describe "GET /api/v1/time_off_requests/:id" do
    it "returns 200 with request data" do
      get api_v1_time_off_request_path(@request1), headers: auth_headers
      assert_response :success
      body = JSON.parse(response.body)
      assert body.key?("data"), "Expected JSON:API data key"
      assert_equal @request1.id, body.dig("data", "id").to_i
    end

    it "returns 404 for nonexistent" do
      get api_v1_time_off_request_path(id: 999999), headers: auth_headers
      assert_response :not_found
    end
  end

  private

  def auth_headers
    { "Authorization" => "Bearer #{@company.api_key}" }
  end
end
