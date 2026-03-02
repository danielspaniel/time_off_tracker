class Api::V1::BaseController < ActionController::API
  before_action :authenticate_api_key!

  private

  def authenticate_api_key!
    api_key = request.headers["Authorization"]&.split(" ")&.last
    @current_company = Company.find_by(api_key: api_key)

    unless @current_company
      render json: { error: "Unauthorized. Invalid API Key." }, status: :unauthorized
    end
  end

  def current_company
    @current_company
  end
end
