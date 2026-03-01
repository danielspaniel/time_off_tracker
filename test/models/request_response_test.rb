require "test_helper"

class RequestResponseTest < ActiveSupport::TestCase
  setup do
    @company = create(:company)
    @manager = create(:user, role: :manager, company: @company)
    @employee = create(:user, role: :employee, company: @company, manager: @manager)
    @time_off_request = create(:time_off_request, user: @employee)
  end

  describe "validations" do
    it "is valid with valid attributes" do
      response = build(:request_response, time_off_request: @time_off_request, user: @manager, status: :approved, comment: "Looks good")
      assert response.valid?
    end

    it "is invalid without a status" do
      response = build(:request_response, time_off_request: @time_off_request, user: @manager, status: nil)
      refute response.valid?
      assert response.errors[:status].present?
    end

    it "requires a comment when denied" do
      response = build(:request_response, time_off_request: @time_off_request, user: @manager, status: :denied, comment: nil)
      refute response.valid?
      assert_includes response.errors[:comment], "can't be blank"
    end

    it "allows a blank comment when approved" do
      response = build(:request_response, time_off_request: @time_off_request, user: @manager, status: :approved, comment: nil)
      assert response.valid?
    end

    it "allows a blank comment when resubmitted" do
      response = build(:request_response, time_off_request: @time_off_request, user: @employee, status: :resubmitted, comment: nil)
      assert response.valid?
    end
  end

  describe "associations" do
    it "belongs to a time_off_request" do
      response = create(:request_response, time_off_request: @time_off_request, user: @manager)
      assert_equal @time_off_request, response.time_off_request
    end

    it "belongs to a user" do
      response = create(:request_response, time_off_request: @time_off_request, user: @manager)
      assert_equal @manager, response.user
    end
  end

  describe "enums" do
    it "supports approved status" do
      response = create(:request_response, time_off_request: @time_off_request, user: @manager, status: :approved)
      assert response.approved?
    end

    it "supports denied status" do
      response = create(:request_response, time_off_request: @time_off_request, user: @manager, status: :denied, comment: "Not now")
      assert response.denied?
    end

    it "supports resubmitted status" do
      response = create(:request_response, time_off_request: @time_off_request, user: @employee, status: :resubmitted)
      assert response.resubmitted?
    end
  end
end
