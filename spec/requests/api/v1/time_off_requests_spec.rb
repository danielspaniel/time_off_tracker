# frozen_string_literal: true

require 'swagger_helper'

RSpec.describe 'api/v1/time_off_requests', type: :request do
  let(:company) { create(:company) }
  let(:manager) { create(:user, role: :manager, company: company) }
  let(:employee) { create(:user, role: :employee, company: company, manager: manager) }
  let(:Authorization) { "Bearer #{company.api_key}" }

  path '/api/v1/time_off_requests' do
    get('list time_off_requests') do
      tags 'Time Off Requests'
      produces 'application/json'
      security [api_key: []]

      response(200, 'successful') do
        before { create(:time_off_request, user: employee, leave_type: :vacation, reason: "Holiday trip") }

        run_test! do |response|
          json = JSON.parse(response.body, symbolize_names: true)
          expect(json[:data].length).to eq(1)
          expect(json[:data].first[:attributes][:reason]).to eq("Holiday trip")
        end
      end

      response(401, 'unauthorized') do
        let(:Authorization) { "Bearer invalid_key" }

        run_test! do |response|
          json = JSON.parse(response.body, symbolize_names: true)
          expect(json[:error]).to include("Unauthorized")
        end
      end
    end
  end

  path '/api/v1/time_off_requests/{id}' do
    parameter name: 'id', in: :path, type: :string, description: 'Time off request ID'

    get('show time_off_request') do
      tags 'Time Off Requests'
      produces 'application/json'
      security [api_key: []]

      response(200, 'successful') do
        let(:time_off_request) { create(:time_off_request, user: employee, leave_type: :sick, reason: "Doctor visit") }
        let(:id) { time_off_request.id }

        run_test! do |response|
          json = JSON.parse(response.body, symbolize_names: true)
          expect(json[:data][:id]).to eq(time_off_request.id.to_s)
          expect(json[:data][:attributes][:reason]).to eq("Doctor visit")
        end
      end

      response(404, 'not found') do
        let(:id) { 'nonexistent' }

        run_test! do |response|
          json = JSON.parse(response.body, symbolize_names: true)
          expect(json[:error]).to include("not found")
        end
      end
    end
  end
end
