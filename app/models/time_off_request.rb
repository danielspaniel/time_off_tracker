class TimeOffRequest < ApplicationRecord
  include Discard::Model
  has_paper_trail only: [ :start_date, :end_date, :leave_type, :reason, :status ]

  belongs_to :user
  has_many :request_responses, dependent: :destroy

  enum :status, { pending: 0, approved: 1, denied: 2 }
  enum :leave_type, { vacation: 0, sick: 1, personal: 2 }

  validates :start_date, :end_date, :leave_type, presence: true
  validate :end_date_after_start_date
  validate :start_date_cannot_be_in_the_past, on: :create
  validate :no_overlapping_requests

  def editable?
    !discarded? && (pending? || denied?)
  end

  def cancellable?
    !discarded? && pending?
  end

  def approvable?
    !discarded? && pending?
  end

  def deniable?
    !discarded? && pending?
  end

  private

  def start_date_cannot_be_in_the_past
    if start_date.present? && start_date < Date.current
      errors.add(:start_date, "can't be in the past")
    end
  end

  def end_date_after_start_date
    return if start_date.blank? || end_date.blank?

    if end_date < start_date
      errors.add(:end_date, "must be after or equal to the start date")
    end
  end

  def no_overlapping_requests
    return if start_date.blank? || end_date.blank? || user_id.blank?

    scope = self.class.kept.where(user_id: user_id)
                .where.not(status: :denied)
                .where("start_date <= ? AND end_date >= ?", end_date, start_date)
    scope = scope.where.not(id: id) if persisted?

    if scope.exists?
      errors.add(:base, "overlaps with an existing time off request")
    end
  end
end
