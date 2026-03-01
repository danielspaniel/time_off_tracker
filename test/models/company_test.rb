require "test_helper"

class CompanyTest < ActiveSupport::TestCase
  describe "validations" do
    it "is valid with a name" do
      company = build(:company, name: "Acme Corp")
      assert company.valid?
    end

    it "is invalid without a name" do
      company = build(:company, name: nil)
      refute company.valid?
      assert_includes company.errors[:name], "can't be blank"
    end
  end

  describe "associations" do
    it "has many users" do
      company = create(:company)
      create(:user, company: company)
      create(:user, company: company)
      assert_equal 2, company.users.count
    end

    it "has many company_dates" do
      company = create(:company)
      create(:company_date, company: company)
      assert_equal 1, company.company_dates.count
    end

    it "destroys associated users when destroyed" do
      company = create(:company)
      create(:user, company: company)
      assert_difference("User.count", -1) { company.destroy }
    end

    it "destroys associated company_dates when destroyed" do
      company = create(:company)
      create(:company_date, company: company)
      assert_difference("CompanyDate.count", -1) { company.destroy }
    end
  end

  describe "API key generation" do
    it "generates an api_key on create" do
      company = create(:company)
      assert company.api_key.present?
      assert_equal 64, company.api_key.length
    end

    it "generates unique api_keys for different companies" do
      company1 = create(:company)
      company2 = create(:company)
      refute_equal company1.api_key, company2.api_key
    end

    describe "#regenerate_api_key!" do
      it "replaces the existing api_key" do
        company = create(:company)
        old_key = company.api_key
        company.regenerate_api_key!
        refute_equal old_key, company.api_key
        assert_equal 64, company.api_key.length
      end
    end
  end
end
