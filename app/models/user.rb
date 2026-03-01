class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  enum :role, { employee: 0, manager: 1, admin: 2 }

  belongs_to :company
  belongs_to :manager, class_name: "User", optional: true
  has_many :direct_reports, class_name: "User", foreign_key: "manager_id", dependent: :nullify
  has_many :time_off_requests, dependent: :destroy
  has_many :request_responses, dependent: :nullify
  has_many :leave_balances, dependent: :destroy

  validates :first_name, :last_name, presence: true
  validate :manager_belongs_to_same_company

  after_create -> { LeaveBalance.create_defaults_for(self) }

  def full_name
    "#{first_name} #{last_name}"
  end

  private

  def manager_belongs_to_same_company
    if manager_id.present? && manager&.company_id != company_id
      errors.add(:manager, "must belong to the same company")
    end
  end
end
