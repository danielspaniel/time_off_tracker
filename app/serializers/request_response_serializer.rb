class RequestResponseSerializer
  include JSONAPI::Serializer
  attributes :status, :comment, :user_id, :created_at
end
