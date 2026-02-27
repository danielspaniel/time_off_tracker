class TimeOffRequest < ApplicationRecord
  belongs_to :user
  has_many :request_responses, dependent: :destroy

  enum :status, { pending: 0, approved: 1, denied: 2 }
  enum :leave_type, { vacation: 0, sick: 1, personal: 2 }

  validates :start_date, :end_date, :leave_type, presence: true
  validate :end_date_after_start_date

  private

  def end_date_after_start_date
    return if start_date.blank? || end_date.blank?

    if end_date < start_date
      errors.add(:end_date, "must be after or equal to the start date")
    end
  end
end
