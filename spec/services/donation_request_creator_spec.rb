require "rails_helper"

RSpec.describe DonationRequestCreator, type: :service do
  let!(:orphanage) do
    Orphanage.create!(
      name: "Panti Asuhan Pengujian Service",
      address: "Jl. Pengujian No. 10"
    )
  end

  let(:valid_attributes) do
    {
      orphanage_id: orphanage.id,
      request_code: "REQ-SERVICE-001",
      donor_name: "Donatur Pengujian",
      donor_email: "donatur@example.test",
      proposed_amount: 500_000,
      status: "pending"
    }
  end

  describe ".call" do
    it "creates a donation request and its creation event" do
      result = nil

      expect {
        result = described_class.call(
          valid_attributes,
          request_id: "request-test-001"
        )
      }.to change(DonationRequest, :count).by(1)
        .and change(DonationRequestEvent, :count).by(1)

      expect(result).to be_success
      expect(result.donation_request.request_code).to eq("REQ-SERVICE-001")

      event = result.donation_request.donation_request_events.first
      expect(event.event_type).to eq("created")
    end

    it "returns not_found when the orphanage does not exist" do
      result = described_class.call(
        valid_attributes.merge(orphanage_id: -1)
      )

      expect(result.success?).to be(false)
      expect(result.error).to eq(:not_found)
      expect(result.donation_request).to be_nil
    end

    it "returns not_found when the orphanage is archived" do
      admin = User.create!(
        name: "Admin Arsip",
        email: "admin-arsip@example.test",
        password: "TestPassword123!",
        role: "admin"
      )

      archive_result = RecordArchiver.call(
        record: orphanage,
        actor: admin,
        reason: "Pengujian arsip",
        archive_type: "temporary"
      )

      expect(archive_result).to be_success

      result = nil

      expect {
        result = described_class.call(valid_attributes)
      }.not_to change(DonationRequest, :count)

      expect(result.success?).to be(false)
      expect(result.error).to eq(:not_found)
      expect(result.donation_request).to be_nil
    end

    it "returns conflict when the request code already exists" do
      DonationRequest.create!(
        orphanage: orphanage,
        request_code: "REQ-SERVICE-001",
        donor_name: "Donatur Sebelumnya",
        proposed_amount: 100_000,
        status: "pending"
      )

      expect {
        result = described_class.call(valid_attributes)
        expect(result.error).to eq(:conflict)
      }.not_to change(DonationRequest, :count)
    end

    it "returns validation_failed when attributes are invalid" do
      result = nil

      expect {
        result = described_class.call(
          valid_attributes.merge(donor_name: "")
        )
      }.not_to change(DonationRequest, :count)

      expect(result.success?).to be(false)
      expect(result.error).to eq(:validation_failed)
      expect(result.donation_request.errors[:donor_name]).to be_present
    end

    it "rolls back the request when creation of its event fails" do
      invalid_event = DonationRequestEvent.new
      invalid_event.errors.add(:event_type, :blank)

      allow(DonationRequestEvent).to receive(:create!).and_raise(
        ActiveRecord::RecordInvalid.new(invalid_event)
      )

      result = nil

      expect {
        result = described_class.call(valid_attributes)
      }.not_to change(DonationRequest, :count)

      expect(DonationRequestEvent.count).to eq(0)
      expect(result.success?).to be(false)
      expect(result.error).to eq(:internal_error)
    end
  end
end
