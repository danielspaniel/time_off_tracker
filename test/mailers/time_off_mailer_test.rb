require "test_helper"

class TimeOffMailerTest < ActionMailer::TestCase
  include FactoryBot::Syntax::Methods

  setup do
    @company  = create(:company)
    @manager  = create(:user, company: @company, role: :manager, first_name: "Jane", last_name: "Boss")
    @employee = create(:user, company: @company, role: :employee, manager: @manager, first_name: "Bob", last_name: "Smith")
  end

  describe "status_update" do
    setup do
      @request = create(:time_off_request, user: @employee, status: :approved)
      @mail    = TimeOffMailer.with(request: @request).status_update
    end

    it "has the correct subject" do
      assert_equal "Time Off Request Approved", @mail.subject
    end

    it "sends to the requesting employee" do
      assert_equal [ @employee.email ], @mail.to
    end

    it "sends from the default address" do
      assert_equal [ "from@example.com" ], @mail.from
    end

    it "includes the employee name in the body" do
      assert_match @employee.first_name, @mail.body.encoded
    end

    it "includes the status in the body" do
      assert_match "approved", @mail.body.encoded
    end
  end

  describe "submitted - new request" do
    setup do
      @request = create(:time_off_request, user: @employee)
      @mail    = TimeOffMailer.with(request: @request, changes: {}).submitted
    end

    it "has the correct subject" do
      assert_equal "New Time Off Request from Bob Smith", @mail.subject
    end

    it "sends to the manager" do
      assert_equal [ @manager.email ], @mail.to
    end

    it "includes 'has submitted a new' in the body" do
      assert_match "has submitted a new", @mail.body.encoded
    end
  end

  describe "submitted - resubmitted with changes" do
    setup do
      @request = create(:time_off_request, user: @employee)
      @changes = { "reason" => [ "Old reason", "New reason" ] }
      @mail    = TimeOffMailer.with(request: @request, changes: @changes).submitted
    end

    it "has the correct subject" do
      assert_equal "Updated Time Off Request from Bob Smith", @mail.subject
    end

    it "includes 'edited and resubmitted' in the body" do
      assert_match "edited and resubmitted", @mail.body.encoded
    end

    it "includes 'What changed' in the body" do
      assert_match "What changed", @mail.body.encoded
    end

    it "includes old and new values" do
      body = @mail.body.encoded
      assert_match "Old reason", body
      assert_match "New reason", body
    end
  end
end
