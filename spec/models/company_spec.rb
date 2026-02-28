require 'rails_helper'

RSpec.describe Company, type: :model do
  describe "validations" do
    it "is valid with a name" do
      company = build(:company, name: "Acme Corp")
      expect(company).to be_valid
    end

    it "is invalid without a name" do
      company = build(:company, name: nil)
      expect(company).not_to be_valid
      expect(company.errors[:name]).to include("can't be blank")
    end
  end

  describe "associations" do
    it "has many users" do
      company = create(:company)
      create(:user, company: company)
      create(:user, company: company)
      expect(company.users.count).to eq(2)
    end

    it "has many company_dates" do
      company = create(:company)
      create(:company_date, company: company)
      expect(company.company_dates.count).to eq(1)
    end

    it "destroys associated users when destroyed" do
      company = create(:company)
      create(:user, company: company)
      expect { company.destroy }.to change(User, :count).by(-1)
    end

    it "destroys associated company_dates when destroyed" do
      company = create(:company)
      create(:company_date, company: company)
      expect { company.destroy }.to change(CompanyDate, :count).by(-1)
    end
  end

  describe "API key generation" do
    it "generates an api_key on create" do
      company = create(:company)
      expect(company.api_key).to be_present
      expect(company.api_key.length).to eq(64)
    end

    it "generates unique api_keys for different companies" do
      company1 = create(:company)
      company2 = create(:company)
      expect(company1.api_key).not_to eq(company2.api_key)
    end

    describe "#regenerate_api_key!" do
      it "replaces the existing api_key" do
        company = create(:company)
        old_key = company.api_key
        company.regenerate_api_key!
        expect(company.api_key).not_to eq(old_key)
        expect(company.api_key.length).to eq(64)
      end
    end
  end
end
