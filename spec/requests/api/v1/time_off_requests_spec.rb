require 'swagger_helper'

RSpec.describe 'api/v1/time_off_requests', type: :request do
  path '/api/v1/time_off_requests' do
    get('list time_off_requests') do
      tags 'Time Off Requests'
      produces 'application/json'
      security [api_key: []]

      response(200, 'successful') do
        schema type: :object,
          properties: {
            data: {
              type: :array,
              items: {
                type: :object,
                properties: {
                  id: { type: :string },
                  type: { type: :string, example: 'time_off_request' },
                  attributes: {
                    type: :object,
                    properties: {
                      start_date: { type: :string, format: :date },
                      end_date: { type: :string, format: :date },
                      status: { type: :string },
                      leave_type: { type: :string },
                      reason: { type: :string, nullable: true },
                      created_at: { type: :string, format: :'date-time' },
                      updated_at: { type: :string, format: :'date-time' }
                    }
                  }
                }
              }
            }
          }

        let(:company) { Company.create(name: "Test Co") }
        let(:Authorization) { "Bearer #{company.api_key}" }
        run_test!
      end

      response(401, 'unauthorized') do
        let(:Authorization) { "Bearer invalid" }
        run_test!
      end
    end
  end

  path '/api/v1/time_off_requests/{id}' do
    parameter name: 'id', in: :path, type: :string, description: 'id'

    get('show time_off_request') do
      tags 'Time Off Requests'
      produces 'application/json'
      security [api_key: []]

      response(200, 'successful') do
        schema type: :object,
          properties: {
            data: {
              type: :object,
              properties: {
                id: { type: :string },
                type: { type: :string, example: 'time_off_request' },
                attributes: {
                  type: :object,
                  properties: {
                    start_date: { type: :string, format: :date },
                    end_date: { type: :string, format: :date },
                    status: { type: :string },
                    leave_type: { type: :string },
                    reason: { type: :string }
                  }
                }
              }
            }
          }

        let(:company) { Company.create!(name: "Test Co") }
        let(:user) { User.create!(first_name: 'John', last_name: 'Doe', email: 'j@example.com', password: 'password', company: company) }
        let(:time_off_request) { TimeOffRequest.create!(user: user, start_date: Date.today, end_date: Date.tomorrow, leave_type: :vacation, reason: 'Test') }
        let(:id) { time_off_request.id }
        let(:Authorization) { "Bearer #{company.api_key}" }
        
        run_test!
      end

      response(404, 'not found') do
        let(:company) { Company.create!(name: "Test Co") }
        let(:id) { 'invalid' }
        let(:Authorization) { "Bearer #{company.api_key}" }
        run_test!
      end
    end
  end
end
