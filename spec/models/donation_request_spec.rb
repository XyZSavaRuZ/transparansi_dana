require 'rails_helper'

RSpec.describe DonationRequest, type: :model do
  let(:orphanage) do
    Orphanage.create!(
      name: "Panti Asuhan Uji",
      address: "Jl. Pengujian No. 1"
    )
  end

  let(:valid_attributes) do
    {
      orphanage: orphanage,
      request_code: "REQ-TEST-001",
      donor_name: "Donatur Uji",
      proposed_amount: 500_000,
      status: "pending"
    }
  end

  describe "validations" do
    it "validates presence of request_code" do
      donation = DonationRequest.new(valid_attributes)
      donation.request_code = nil

      expect(donation).not_to be_valid
      expect(donation.errors[:request_code]).to include("can't be blank")
    end

    it "validates uniqueness of request_code" do
      DonationRequest.create!(valid_attributes)

      duplicate = DonationRequest.new(valid_attributes)

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:request_code]).to include("has already been taken")
    end

    it "validates presence of donor_name" do
      donation = DonationRequest.new(valid_attributes)
      donation.donor_name = nil

      expect(donation).not_to be_valid
      expect(donation.errors[:donor_name]).to include("can't be blank")
    end

    it "allows an empty donor email" do
      donation = DonationRequest.new(
        valid_attributes.merge(donor_email: "")
      )

      expect(donation).to be_valid
    end

    it "rejects an invalid donor email" do
      donation = DonationRequest.new(
        valid_attributes.merge(donor_email: "email-salah")
      )

      expect(donation).not_to be_valid
      expect(donation.errors[:donor_email]).to be_present
    end

    it "requires proposed_amount to be greater than zero" do
      donation = DonationRequest.new(
        valid_attributes.merge(proposed_amount: 0)
      )

      expect(donation).not_to be_valid
      expect(donation.errors[:proposed_amount]).not_to be_empty
    end

    it "only accepts permitted status values" do
      donation = DonationRequest.new(
        valid_attributes.merge(status: "invalid")
      )

      expect(donation).not_to be_valid
      expect(donation.errors[:status]).not_to be_empty
    end
  end
end
