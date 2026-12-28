require "rails_helper"

RSpec.describe Donation, type: :model do
  let!(:orphanage) do
    Orphanage.create!(
      name: "Panti Asuhan Uji Donasi",
      address: "Jl. Pengujian No. 1"
    )
  end

  let(:valid_attributes) do
    {
      orphanage: orphanage,
      donation_code: "DON-TEST-001",
      donor_name: "Donatur Uji",
      donor_email: "donatur@example.test",
      amount: 500_000,
      donation_date: Date.current,
      payment_method: "transfer",
      description: "Donasi untuk kebutuhan panti"
    }
  end

  it "is valid with valid attributes" do
    donation = Donation.new(valid_attributes)

    expect(donation).to be_valid
  end

  it "requires a donation code" do
    donation = Donation.new(valid_attributes.merge(donation_code: nil))

    expect(donation).not_to be_valid
    expect(donation.errors[:donation_code]).to be_present
  end

  it "requires a unique donation code" do
    Donation.create!(valid_attributes)

    duplicate = Donation.new(valid_attributes)

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:donation_code]).to be_present
  end

  it "requires a donor name" do
    donation = Donation.new(valid_attributes.merge(donor_name: ""))

    expect(donation).not_to be_valid
    expect(donation.errors[:donor_name]).to be_present
  end

  it "requires an amount greater than zero" do
    donation = Donation.new(valid_attributes.merge(amount: 0))

    expect(donation).not_to be_valid
    expect(donation.errors[:amount]).to be_present
  end

  it "requires a donation date" do
    donation = Donation.new(valid_attributes.merge(donation_date: nil))

    expect(donation).not_to be_valid
    expect(donation.errors[:donation_date]).to be_present
  end

  it "requires a payment method" do
    donation = Donation.new(valid_attributes.merge(payment_method: ""))

    expect(donation).not_to be_valid
    expect(donation.errors[:payment_method]).to be_present
  end

  it "rejects an unsupported payment method" do
    donation = Donation.new(
      valid_attributes.merge(payment_method: "bitcoin")
    )

    expect(donation).not_to be_valid
    expect(donation.errors[:payment_method]).to be_present
  end

  it "allows all supported payment methods" do
    DonationRequest::PAYMENT_METHODS.each do |method|
      donation = Donation.new(
        valid_attributes.merge(payment_method: method)
      )

      expect(donation).to be_valid
    end
  end

  it "allows an empty donor email" do
    donation = Donation.new(valid_attributes.merge(donor_email: ""))

    expect(donation).to be_valid
  end

  it "rejects an invalid donor email" do
    donation = Donation.new(valid_attributes.merge(donor_email: "email-salah"))

    expect(donation).not_to be_valid
    expect(donation.errors[:donor_email]).to be_present
  end

  it "requires an orphanage" do
    donation = Donation.new(valid_attributes.merge(orphanage: nil))

    expect(donation).not_to be_valid
    expect(donation.errors[:orphanage]).to be_present
  end

  it "prevents two official donations from referencing the same request at database level" do
    donation_request = DonationRequest.create!(
      orphanage: orphanage,
      request_code: "REQ-UNIQUE-001",
      donor_name: "Donatur Pengujian",
      proposed_amount: 500_000,
      status: "pending"
    )

    Donation.create!(
      valid_attributes.merge(
        donation_request: donation_request,
        donation_code: "DON-UNIQUE-001"
      )
    )

    duplicate = Donation.new(
      valid_attributes.merge(
        donation_request: donation_request,
        donation_code: "DON-UNIQUE-002"
      )
    )

    expect {
      duplicate.save!(validate: false)
    }.to raise_error(ActiveRecord::RecordNotUnique)
  end
end
