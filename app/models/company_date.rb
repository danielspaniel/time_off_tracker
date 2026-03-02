class CompanyDate < ApplicationRecord
  belongs_to :company

  enum :date_type, { holiday: 0, blackout: 1 }

  validates :date, :name, :date_type, presence: true
  validates :date, uniqueness: { scope: [ :company_id, :date_type ] }

  scope :holidays, -> { where(date_type: :holiday) }
  scope :blackouts, -> { where(date_type: :blackout) }
  scope :for_range, ->(start_date, end_date) { where(date: start_date..end_date) }
end
