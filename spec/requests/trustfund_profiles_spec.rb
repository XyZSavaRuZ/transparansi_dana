require 'rails_helper'

RSpec.describe "TrustfundProfiles", type: :request do
  let!(:orphanage) do
    Orphanage.create!(
      name: "Panti Asuhan Publik",
      address: "Jl. Pengujian Publik No. 1"
    )
  end

  let!(:other_orphanage) do
    Orphanage.create!(
      name: "Panti Asuhan Lain",
      address: "Jl. Pengujian Lain No. 2"
    )
  end

  let!(:admin) do
    User.create!(
      orphanage: orphanage,
      name: "Admin Pengujian Publik",
      email: "admin-publik@example.test",
      password: "TestPassword123!",
      role: "admin"
    )
  end

  let(:valid_attributes) do
    {
      donor_name: "Donatur Publik",
      donor_email: "donatur-publik@example.test",
      proposed_amount: 500_000,
      donation_date: Date.current,
      payment_method: "transfer",
      description: "Pengajuan donasi melalui profil publik"
    }
  end

  describe "GET /trustfund/:id" do
    it "menampilkan formulir pengajuan donasi publik" do
      get trustfund_profile_path(orphanage)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Formulir Pengajuan Donasi")

      %w[
        donor_name
        donor_email
        proposed_amount
        donation_date
        payment_method
        description
      ].each do |field|
        expect(response.body).to include("donation_request[#{field}]")
      end
    end

    it "excludes archived donations from public statistics, chart, and history" do
      active_donation = Donation.create!(
        orphanage: orphanage,
        donation_code: "DON-PUBLIC-ACTIVE",
        donor_name: "Donatur Aktif",
        amount: 300_000,
        donation_date: Date.current,
        payment_method: "transfer"
      )

      archived_donation = Donation.create!(
        orphanage: orphanage,
        donation_code: "DON-PUBLIC-ARCHIVED",
        donor_name: "Donatur Terarsip",
        amount: 900_000,
        donation_date: Date.current,
        payment_method: "transfer"
      )

      result = RecordArchiver.call(
        record: archived_donation,
        actor: admin,
        reason: "Pengarsipan untuk pengujian transparansi publik"
      )
      expect(result).to be_success

      get trustfund_profile_path(orphanage)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(active_donation.donation_code)
      expect(response.body).not_to include(archived_donation.donation_code)
      expect(response.body).to include('data-count-value="300000.0"')
      expect(response.body).to include('data-count-value="1"')
      expect(response.body).to include("Rp300.000")
      expect(response.body).not_to include("Rp900.000")
      expect(response.body).not_to include("Rp1.200.000")
    end

    it "menolak akses publik ke profil panti yang diarsipkan" do
      result = RecordArchiver.call(
        record: orphanage,
        actor: admin,
        reason: "Pengarsipan sementara untuk pengujian",
        archive_type: "temporary"
      )

      expect(result).to be_success

      get trustfund_profile_path(orphanage)

      expect(response).to redirect_to(orphanages_path)
      expect(flash[:alert]).to include("tidak tersedia")
    end
  end

  describe "POST /trustfund/:id/donation-requests" do
    it "menyimpan seluruh data publik tanpa login dan menggunakan panti dari URL" do
      donations_before = Donation.count

      expect {
        post create_trustfund_donation_request_path(orphanage),
             params: {
               donation_request: valid_attributes.merge(
                 orphanage_id: other_orphanage.id
               )
             }
      }.to change(DonationRequest, :count).by(1)
       .and change(DonationRequestEvent, :count).by(1)

      expect(response).to redirect_to(trustfund_profile_path(orphanage))

      donation_request = DonationRequest.order(:id).last

      expect(donation_request.orphanage_id).to eq(orphanage.id)
      expect(donation_request.orphanage_id).not_to eq(other_orphanage.id)
      expect(donation_request.request_code).to start_with("REQ-")
      expect(donation_request.status).to eq("pending")

      expect(donation_request.donor_name).to eq("Donatur Publik")
      expect(donation_request.donor_email).to eq("donatur-publik@example.test")
      expect(donation_request.proposed_amount).to eq(500_000)
      expect(donation_request.donation_date).to eq(Date.current)
      expect(donation_request.payment_method).to eq("transfer")
      expect(donation_request.description).to eq(
        "Pengajuan donasi melalui profil publik"
      )

      expect(Donation.count).to eq(donations_before)
    end

    it "menolak pengajuan donasi baru ke panti yang diarsipkan" do
      result = RecordArchiver.call(
        record: orphanage,
        actor: admin,
        reason: "Pengarsipan sementara untuk pengujian",
        archive_type: "temporary"
      )

      expect(result).to be_success

      expect {
        post create_trustfund_donation_request_path(orphanage),
             params: {
               donation_request: valid_attributes
             }
      }.to change(DonationRequest, :count).by(0)
       .and change(DonationRequestEvent, :count).by(0)

      expect(response).to redirect_to(orphanages_path)
      expect(flash[:alert]).to include("tidak tersedia")
    end
  end
end