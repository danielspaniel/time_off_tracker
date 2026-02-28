require 'rails_helper'

RSpec.describe "CompanyDates", type: :request do
  before do
    @company = create(:company)
    @admin = create(:user, role: :admin, company: @company)
    @manager = create(:user, role: :manager, company: @company)
    @employee = create(:user, role: :employee, company: @company, manager: @manager)
  end

  describe "GET /company_dates" do
    context "as admin" do
      before { sign_in @admin }

      it "lists holidays and blackout dates" do
        holiday = create(:company_date, :holiday, company: @company, name: "Independence Day", date: Date.new(2026, 7, 4))
        blackout = create(:company_date, :blackout, company: @company, name: "Year End Close", date: Date.new(2026, 12, 31))

        get company_dates_path
        expect(response).to have_http_status(:success)
        expect(response.body).to include("Independence Day")
        expect(response.body).to include("Year End Close")
      end
    end

    context "as manager" do
      before { sign_in @manager }

      it "redirects with unauthorized" do
        get company_dates_path
        expect(response).to redirect_to(root_path)
      end
    end

    context "as employee" do
      before { sign_in @employee }

      it "redirects with unauthorized" do
        get company_dates_path
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "POST /company_dates" do
    before { sign_in @admin }

    it "creates a holiday" do
      expect {
        post company_dates_path, params: { company_date: { date: "2026-12-25", name: "Christmas", date_type: "holiday" } }
      }.to change(CompanyDate, :count).by(1)
      expect(response).to redirect_to(company_dates_path)
    end

    it "creates a blackout date" do
      expect {
        post company_dates_path, params: { company_date: { date: "2026-12-31", name: "Year End", date_type: "blackout" } }
      }.to change(CompanyDate, :count).by(1)
    end

    it "rejects invalid data" do
      post company_dates_path, params: { company_date: { date: "", name: "", date_type: "" } }
      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe "PATCH /company_dates/:id" do
    before { sign_in @admin }

    it "updates the company date" do
      cd = create(:company_date, :holiday, company: @company, name: "Old Name")
      patch company_date_path(cd), params: { company_date: { name: "New Name" } }
      expect(cd.reload.name).to eq("New Name")
      expect(response).to redirect_to(company_dates_path)
    end
  end

  describe "DELETE /company_dates/:id" do
    before { sign_in @admin }

    it "removes the company date" do
      cd = create(:company_date, :holiday, company: @company)
      expect {
        delete company_date_path(cd)
      }.to change(CompanyDate, :count).by(-1)
      expect(response).to redirect_to(company_dates_path)
    end
  end

  describe "calendar integration" do
    before { sign_in @employee }

    it "includes company dates in calendar events" do
      holiday = create(:company_date, :holiday, company: @company, name: "Test Holiday", date: Date.new(2026, 7, 4))

      get events_calendar_index_path(format: :json, start: "2026-07-01", end: "2026-07-31")
      expect(response).to have_http_status(:success)

      events = JSON.parse(response.body)
      holiday_event = events.find { |e| e["title"] == "Test Holiday" }
      expect(holiday_event).to be_present
      expect(holiday_event["display"]).to eq("background")
      expect(holiday_event["color"]).to eq("#d4edda")
    end
  end
end
