require 'rails_helper'

RSpec.describe "API V1 TimeOffRequests (functional)", type: :request do
  before do
    @company = create(:company)
    @other_company = create(:company)
    @manager = create(:user, role: :manager, company: @company, first_name: "Mike", last_name: "Boss")
    @employee = create(:user, role: :employee, company: @company, manager: @manager, first_name: "Jim", last_name: "Worker")
    @other_employee = create(:user, role: :employee, company: @other_company, first_name: "Other", last_name: "Person")
  end

  describe "GET /api/v1/time_off_requests" do
    it "returns only requests belonging to the company" do
      own_request = create(:time_off_request, user: @employee, leave_type: :vacation, reason: "Beach")
      create(:time_off_request, user: @other_employee, leave_type: :sick)

      get "/api/v1/time_off_requests", headers: { "Authorization" => "Bearer #{@company.api_key}" }

      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      expect(json["data"].length).to eq(1)
      expect(json["data"].first["id"]).to eq(own_request.id.to_s)
      expect(json["data"].first["attributes"]["leave_type"]).to eq("vacation")
    end

    it "excludes soft-deleted requests" do
      kept = create(:time_off_request, user: @employee, leave_type: :vacation)
      cancelled = create(:time_off_request, user: @employee, leave_type: :sick, start_date: Date.tomorrow + 10.days, end_date: Date.tomorrow + 12.days)
      cancelled.discard

      get "/api/v1/time_off_requests", headers: { "Authorization" => "Bearer #{@company.api_key}" }

      json = JSON.parse(response.body)
      expect(json["data"].length).to eq(1)
      expect(json["data"].first["id"]).to eq(kept.id.to_s)
    end

    it "returns 401 for an invalid API key" do
      get "/api/v1/time_off_requests", headers: { "Authorization" => "Bearer bogus" }

      expect(response).to have_http_status(:unauthorized)
      json = JSON.parse(response.body)
      expect(json["error"]).to include("Unauthorized")
    end

    it "returns 401 when no Authorization header is sent" do
      get "/api/v1/time_off_requests"

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "GET /api/v1/time_off_requests/:id" do
    it "returns the request details for a valid company request" do
      time_off_request = create(:time_off_request, user: @employee, leave_type: :vacation, reason: "Holiday")

      get "/api/v1/time_off_requests/#{time_off_request.id}", headers: { "Authorization" => "Bearer #{@company.api_key}" }

      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      expect(json["data"]["id"]).to eq(time_off_request.id.to_s)
      expect(json["data"]["attributes"]["reason"]).to eq("Holiday")
      expect(json["data"]["attributes"]["status"]).to eq("pending")
    end

    it "returns 404 for a request belonging to another company" do
      other_request = create(:time_off_request, user: @other_employee)

      get "/api/v1/time_off_requests/#{other_request.id}", headers: { "Authorization" => "Bearer #{@company.api_key}" }

      expect(response).to have_http_status(:not_found)
      json = JSON.parse(response.body)
      expect(json["error"]).to include("not found")
    end

    it "returns 404 for a nonexistent request" do
      get "/api/v1/time_off_requests/999999", headers: { "Authorization" => "Bearer #{@company.api_key}" }

      expect(response).to have_http_status(:not_found)
    end

    it "returns 404 for a soft-deleted request" do
      time_off_request = create(:time_off_request, user: @employee)
      time_off_request.discard

      get "/api/v1/time_off_requests/#{time_off_request.id}", headers: { "Authorization" => "Bearer #{@company.api_key}" }

      expect(response).to have_http_status(:not_found)
    end
  end
end
