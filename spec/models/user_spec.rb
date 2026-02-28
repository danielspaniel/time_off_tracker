require 'rails_helper'

RSpec.describe User, type: :model do
  describe 'validations' do
    it 'is invalid when manager belongs to a different company' do
      company = create(:company)
      other_company = create(:company)
      manager = create(:user, role: :manager, company: other_company)
      user = build(:user, company: company, manager: manager)

      expect(user).not_to be_valid
      expect(user.errors[:manager]).to include("must belong to the same company")
    end

    it 'is valid when manager belongs to the same company' do
      company = create(:company)
      manager = create(:user, role: :manager, company: company)
      user = build(:user, company: company, manager: manager)

      expect(user).to be_valid
    end
  end
end
