class RequestResponse < ApplicationRecord
  belongs_to :time_off_request
  belongs_to :user

  enum :status, { approved: 1, denied: 2, resubmitted: 3 }

  validates :status, presence: true
  validates :comment, presence: true, if: -> { denied? }
end
