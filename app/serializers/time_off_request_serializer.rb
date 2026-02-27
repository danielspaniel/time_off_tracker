class TimeOffRequestSerializer
  include JSONAPI::Serializer
  
  attributes :start_date, :end_date, :status, :leave_type, :reason, :created_at, :updated_at

  belongs_to :user
  has_many :request_responses
end
