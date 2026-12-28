require "rails_helper"

RSpec.describe DonationRequestEvent, type: :model do
  let!(:orphanage) do
    Orphanage.create!(
      name: "Panti Uji Riwayat",
      address: "Jl. Pengujian No. 20"
    )
  end

  let!(:donation_request) do
    DonationRequest.create!(
      orphanage: orphanage,
      request_code: "REQ-EVENT-001",
      donor_name: "Donatur Pengujian",
      proposed_amount: 500_000,
      status: "pending"
    )
  end

  let!(:event) do
    DonationRequestEvent.create!(
      donation_request: donation_request,
      event_type: "created",
      description: "Pengajuan diterima"
    )
  end

  it "is valid with a supported event type" do
    expect(event).to be_valid
  end

  it "requires an event type" do
    event.event_type = nil

    expect(event).not_to be_valid
  end

  it "prevents updates through direct database operations" do
    expect {
      DonationRequestEvent.transaction(requires_new: true) do
        DonationRequestEvent.where(id: event.id).update_all(
          description: "Riwayat dimanipulasi"
        )
      end
    }.to raise_error(ActiveRecord::StatementInvalid)
  end

  it "prevents deletion through direct database operations" do
    expect {
      DonationRequestEvent.transaction(requires_new: true) do
        DonationRequestEvent.where(id: event.id).delete_all
      end
    }.to raise_error(ActiveRecord::StatementInvalid)
  end

  it "prevents physical deletion of its parent request" do
    expect {
      donation_request.destroy!
    }.to raise_error(ActiveRecord::RecordNotDestroyed)

    expect(DonationRequest.exists?(donation_request.id)).to be true
    expect(DonationRequestEvent.exists?(event.id)).to be true
  end
end
