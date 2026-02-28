require 'rails_helper'

RSpec.describe RequestResponse, type: :model do
  let(:company) { create(:company) }
  let(:manager) { create(:user, role: :manager, company: company) }
  let(:employee) { create(:user, role: :employee, company: company, manager: manager) }
  let(:time_off_request) { create(:time_off_request, user: employee) }

  describe "validations" do
    it "is valid with valid attributes" do
      response = build(:request_response, time_off_request: time_off_request, user: manager, status: :approved, comment: "Looks good")
      expect(response).to be_valid
    end

    it "is invalid without a status" do
      response = build(:request_response, time_off_request: time_off_request, user: manager, status: nil)
      expect(response).not_to be_valid
      expect(response.errors[:status]).to be_present
    end

    it "requires a comment when denied" do
      response = build(:request_response, time_off_request: time_off_request, user: manager, status: :denied, comment: nil)
      expect(response).not_to be_valid
      expect(response.errors[:comment]).to include("can't be blank")
    end

    it "allows a blank comment when approved" do
      response = build(:request_response, time_off_request: time_off_request, user: manager, status: :approved, comment: nil)
      expect(response).to be_valid
    end

    it "allows a blank comment when resubmitted" do
      response = build(:request_response, time_off_request: time_off_request, user: employee, status: :resubmitted, comment: nil)
      expect(response).to be_valid
    end
  end

  describe "associations" do
    it "belongs to a time_off_request" do
      response = create(:request_response, time_off_request: time_off_request, user: manager)
      expect(response.time_off_request).to eq(time_off_request)
    end

    it "belongs to a user" do
      response = create(:request_response, time_off_request: time_off_request, user: manager)
      expect(response.user).to eq(manager)
    end
  end

  describe "enums" do
    it "supports approved status" do
      response = create(:request_response, time_off_request: time_off_request, user: manager, status: :approved)
      expect(response).to be_approved
    end

    it "supports denied status" do
      response = create(:request_response, time_off_request: time_off_request, user: manager, status: :denied, comment: "Not now")
      expect(response).to be_denied
    end

    it "supports resubmitted status" do
      response = create(:request_response, time_off_request: time_off_request, user: employee, status: :resubmitted)
      expect(response).to be_resubmitted
    end
  end
end
