class Company < ApplicationRecord
  has_many :users, dependent: :destroy
  has_many :company_dates, dependent: :destroy

  validates :name, presence: true

  before_create :generate_api_key

  def regenerate_api_key!
    update!(api_key: SecureRandom.hex(32))
  end

  private

  def generate_api_key
    self.api_key = SecureRandom.hex(32)
  end
end
