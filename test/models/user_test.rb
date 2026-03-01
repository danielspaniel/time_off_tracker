require "test_helper"

class UserTest < ActiveSupport::TestCase
  describe "manager_belongs_to_same_company" do
    it "is invalid when manager belongs to a different company" do
      company_a = create(:company)
      company_b = create(:company)
      manager = create(:user, role: :manager, company: company_b)
      user = build(:user, company: company_a, manager: manager)
      refute user.valid?
      assert_includes user.errors[:manager], "must belong to the same company"
    end

    it "is valid when manager belongs to the same company" do
      company = create(:company)
      manager = create(:user, role: :manager, company: company)
      user = build(:user, company: company, manager: manager)
      assert user.valid?
    end
  end
end
