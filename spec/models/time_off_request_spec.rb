require 'rails_helper'

RSpec.describe TimeOffRequest, type: :model do
  describe 'validations' do
    it 'is valid with valid attributes' do
      user = create(:user)
      request = build(:time_off_request, user: user)
      expect(request).to be_valid
    end

    it 'is invalid without a start_date' do
      user = create(:user)
      request = build(:time_off_request, user: user, start_date: nil)
      expect(request).not_to be_valid
      expect(request.errors[:start_date]).to include("can't be blank")
    end

    it 'is invalid without an end_date' do
      user = create(:user)
      request = build(:time_off_request, user: user, end_date: nil)
      expect(request).not_to be_valid
      expect(request.errors[:end_date]).to include("can't be blank")
    end

    it 'is invalid without a leave_type' do
      user = create(:user)
      request = build(:time_off_request, user: user, leave_type: nil)
      expect(request).not_to be_valid
      expect(request.errors[:leave_type]).to include("can't be blank")
    end

    describe '#start_date_cannot_be_in_the_past' do
      it 'is invalid if start_date is in the past on create' do
        user = create(:user)
        request = build(:time_off_request, user: user, start_date: Date.yesterday, end_date: Date.tomorrow)
        expect(request).not_to be_valid
        expect(request.errors[:start_date]).to include("can't be in the past")
      end

      it 'is valid if start_date is today' do
        user = create(:user)
        request = build(:time_off_request, user: user, start_date: Date.today, end_date: Date.tomorrow)
        expect(request).to be_valid
      end

      it 'is valid if start_date is in the future' do
        user = create(:user)
        request = build(:time_off_request, user: user, start_date: Date.tomorrow, end_date: Date.tomorrow + 1.day)
        expect(request).to be_valid
      end

      it 'does not validate start_date in the past on update' do
        user = create(:user)
        request = create(:time_off_request, user: user, start_date: Date.tomorrow, end_date: Date.tomorrow + 1.day)

        request.start_date = Date.yesterday
        request.status = :approved

        expect(request).to be_valid
      end
    end

    describe 'associations' do
      it 'belongs to a user' do
        user = create(:user)
        request = create(:time_off_request, user: user)
        expect(request.user).to eq(user)
      end

      it 'has many request_responses' do
        user = create(:user)
        request = create(:time_off_request, user: user)
        expect(request.request_responses).to eq([])
      end
    end

    describe 'enums' do
      it 'defines status enum' do
        user = create(:user)
        request = create(:time_off_request, user: user, status: :approved)
        expect(request.approved?).to be true
        expect(request.pending?).to be false
      end

      it 'defines leave_type enum' do
        user = create(:user)
        request = create(:time_off_request, user: user, leave_type: :sick)
        expect(request.sick?).to be true
        expect(request.vacation?).to be false
      end
    end

    describe 'soft delete (discard)' do
      it 'can be discarded and queried with .kept' do
        user = create(:user)
        request = create(:time_off_request, user: user)

        expect(TimeOffRequest.kept.count).to eq(1)
        request.discard
        expect(TimeOffRequest.kept.count).to eq(0)
        expect(request.discarded?).to be true
      end
    end

    describe '#no_overlapping_requests' do
      let(:user) { create(:user) }

      it 'is invalid when dates fully overlap an existing pending request' do
        create(:time_off_request, user: user, start_date: Date.tomorrow, end_date: Date.tomorrow + 3.days, status: :pending)
        overlapping = build(:time_off_request, user: user, start_date: Date.tomorrow + 1.day, end_date: Date.tomorrow + 2.days)
        expect(overlapping).not_to be_valid
        expect(overlapping.errors[:base]).to include("overlaps with an existing time off request")
      end

      it 'is invalid when dates partially overlap an existing approved request' do
        create(:time_off_request, user: user, start_date: Date.tomorrow, end_date: Date.tomorrow + 3.days, status: :approved)
        overlapping = build(:time_off_request, user: user, start_date: Date.tomorrow + 2.days, end_date: Date.tomorrow + 5.days)
        expect(overlapping).not_to be_valid
        expect(overlapping.errors[:base]).to include("overlaps with an existing time off request")
      end

      it 'is invalid when new request wraps around an existing request' do
        create(:time_off_request, user: user, start_date: Date.tomorrow + 2.days, end_date: Date.tomorrow + 3.days, status: :pending)
        overlapping = build(:time_off_request, user: user, start_date: Date.tomorrow, end_date: Date.tomorrow + 5.days)
        expect(overlapping).not_to be_valid
      end

      it 'is invalid when start_date matches existing end_date (single-day overlap)' do
        create(:time_off_request, user: user, start_date: Date.tomorrow, end_date: Date.tomorrow + 2.days, status: :pending)
        overlapping = build(:time_off_request, user: user, start_date: Date.tomorrow + 2.days, end_date: Date.tomorrow + 4.days)
        expect(overlapping).not_to be_valid
      end

      it 'is valid when dates do not overlap' do
        create(:time_off_request, user: user, start_date: Date.tomorrow, end_date: Date.tomorrow + 2.days, status: :pending)
        non_overlapping = build(:time_off_request, user: user, start_date: Date.tomorrow + 3.days, end_date: Date.tomorrow + 5.days)
        expect(non_overlapping).to be_valid
      end

      it 'is valid when overlapping request belongs to a different user' do
        other_user = create(:user)
        create(:time_off_request, user: other_user, start_date: Date.tomorrow, end_date: Date.tomorrow + 3.days, status: :pending)
        request = build(:time_off_request, user: user, start_date: Date.tomorrow, end_date: Date.tomorrow + 3.days)
        expect(request).to be_valid
      end

      it 'is valid when overlapping request was denied' do
        create(:time_off_request, user: user, start_date: Date.tomorrow, end_date: Date.tomorrow + 3.days, status: :denied)
        request = build(:time_off_request, user: user, start_date: Date.tomorrow, end_date: Date.tomorrow + 3.days)
        expect(request).to be_valid
      end

      it 'is valid when overlapping request was cancelled (discarded)' do
        cancelled = create(:time_off_request, user: user, start_date: Date.tomorrow, end_date: Date.tomorrow + 3.days, status: :pending)
        cancelled.discard
        request = build(:time_off_request, user: user, start_date: Date.tomorrow, end_date: Date.tomorrow + 3.days)
        expect(request).to be_valid
      end

      it 'does not conflict with itself on update' do
        request = create(:time_off_request, user: user, start_date: Date.tomorrow, end_date: Date.tomorrow + 3.days)
        request.reason = "Updated reason"
        expect(request).to be_valid
      end
    end

    describe '#end_date_after_start_date' do
      it 'is invalid if end_date is before start_date' do
        user = create(:user)
        request = build(:time_off_request, user: user, start_date: Date.tomorrow, end_date: Date.today)
        expect(request).not_to be_valid
        expect(request.errors[:end_date]).to include("must be after or equal to the start date")
      end

      it 'is valid if end_date is equal to start_date' do
        user = create(:user)
        request = build(:time_off_request, user: user, start_date: Date.tomorrow, end_date: Date.tomorrow)
        expect(request).to be_valid
      end
    end
  end
end
