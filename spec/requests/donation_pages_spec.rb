require "rails_helper"

RSpec.describe "DonationPages", type: :request do
  let!(:orphanage) do
    Orphanage.create!(
      name: "Panti Asuhan Halaman A",
      address: "Jl. Halaman A No. 1"
    )
  end

  let!(:other_orphanage) do
    Orphanage.create!(
      name: "Panti Asuhan Halaman B",
      address: "Jl. Halaman B No. 2"
    )
  end

  let!(:admin) do
    User.create!(
      orphanage: orphanage,
      name: "Admin Halaman",
      email: "admin-halaman@example.test",
      password: "TestPassword123!",
      role: "admin"
    )
  end

  let!(:staff) do
    User.create!(
      orphanage: orphanage,
      name: "Staff Halaman",
      email: "staff-halaman@example.test",
      password: "TestPassword123!",
      role: "staff"
    )
  end

  let(:valid_attributes) do
    {
      donation_code: "DON-PAGE-001",
      donor_name: "Donatur Halaman",
      donor_email: "donatur-halaman@example.test",
      amount: 500_000,
      donation_date: Date.current,
      payment_method: "transfer",
      description: "Donasi melalui halaman"
    }
  end

  def login_as(user)
    post "/login",
         params: {
           email: user.email,
           password: "TestPassword123!"
         },
         as: :json

    expect(response).to have_http_status(:ok)
  end

  describe "GET /donation-management" do
    it "redirects unauthenticated users to login" do
      get "/donation-management"

      expect(response).to have_http_status(:redirect)
      expect(response).to redirect_to(login_path)
    end

    it "allows admin to view the donation list" do
      login_as(admin)

      get "/donation-management"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Daftar Donasi")
    end

    it "excludes archived donations from the donation list" do
      login_as(admin)

      active_donation = Donation.create!(
        valid_attributes.merge(
          donation_code: "DON-PAGE-ACTIVE",
          orphanage: orphanage
        )
      )

      archived_donation = Donation.create!(
        valid_attributes.merge(
          donation_code: "DON-PAGE-ARCHIVED",
          orphanage: orphanage
        )
      )

      result = RecordArchiver.call(
        record: archived_donation,
        actor: admin,
        reason: "Pengarsipan untuk pengujian daftar donasi"
      )
      expect(result).to be_success

      get "/donation-management"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(active_donation.donation_code)
      expect(response.body).not_to include(archived_donation.donation_code)
    end

    it "rejects staff login and redirects staff from the donation list" do
      post "/login",
           params: {
             email: staff.email,
             password: "TestPassword123!"
           },
           as: :json

      expect(response).to have_http_status(:unauthorized)

      get "/donation-management"

      expect(response).to have_http_status(:redirect)
      expect(response).to redirect_to(login_path)
    end
  end

  describe "GET /donation-management/new" do
    it "redirects unauthenticated users to login" do
      get "/donation-management/new"

      expect(response).to have_http_status(:redirect)
      expect(response).to redirect_to(login_path)
    end

    it "allows admin to open the donation form" do
      login_as(admin)

      get "/donation-management/new"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Input Donasi")
    end

    it "rejects staff login and redirects staff from the donation form" do
      post "/login",
           params: {
             email: staff.email,
             password: "TestPassword123!"
           },
           as: :json

      expect(response).to have_http_status(:unauthorized)

      get "/donation-management/new"

      expect(response).to have_http_status(:redirect)
      expect(response).to redirect_to(login_path)
    end
  end

  describe "POST /donation-management" do
    it "allows admin to create a donation" do
      login_as(admin)

      expect {
        post "/donation-management",
             params: {
               donation: valid_attributes.merge(
                 orphanage_id: orphanage.id
               )
             }
      }.to change(Donation, :count).by(1)

      expect(response).to have_http_status(:redirect)
      expect(response).to redirect_to(donation_management_path)

      donation = Donation.find_by!(
        donation_code: "DON-PAGE-001"
      )

      expect(donation.orphanage_id).to eq(orphanage.id)
    end

    it "rejects staff from creating a donation for their own orphanage" do
      post "/login",
           params: {
             email: staff.email,
             password: "TestPassword123!"
           },
           as: :json

      expect(response).to have_http_status(:unauthorized)

      expect {
        post "/donation-management",
             params: {
               donation: valid_attributes.merge(
                 orphanage_id: orphanage.id
               )
             }
      }.not_to change(Donation, :count)

      expect(response).to have_http_status(:redirect)
      expect(response).to redirect_to(login_path)
    end

    it "rejects staff from creating a donation for another orphanage" do
      post "/login",
           params: {
             email: staff.email,
             password: "TestPassword123!"
           },
           as: :json

      expect(response).to have_http_status(:unauthorized)

      expect {
        post "/donation-management",
             params: {
               donation: valid_attributes.merge(
                 orphanage_id: other_orphanage.id
               )
             }
      }.not_to change(Donation, :count)

      expect(response).to have_http_status(:redirect)
      expect(response).to redirect_to(login_path)
    end

    it "rejects invalid donation data" do
      login_as(admin)

      expect {
        post "/donation-management",
             params: {
               donation: valid_attributes.merge(
                 amount: 0
               )
             }
      }.not_to change(Donation, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Data belum dapat disimpan")
    end

    it "rejects an unknown orphanage for admin" do
      login_as(admin)

      expect {
        post "/donation-management",
             params: {
               donation: valid_attributes.merge(
                 orphanage_id: -1
               )
             }
      }.not_to change(Donation, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end
  end

      it "rejects admin from creating a manual donation for an archived orphanage" do
      login_as(admin)

      result = RecordArchiver.call(
        record: orphanage,
        actor: admin,
        reason: "Pengarsipan sementara untuk pengujian",
        archive_type: "temporary"
      )

      expect(result).to be_success

      expect {
        post "/donation-management",
             params: {
               donation: valid_attributes.merge(
                 donation_code: "DON-ARCHIVED-MANUAL-001",
                 orphanage_id: orphanage.id
               )
             }
      }.not_to change(Donation, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("sedang diarsipkan")
    end

  describe "Verifikasi pengajuan donasi publik" do
    let(:donation_request) do
      DonationRequest.create!(
        orphanage: orphanage,
        request_code: "REQ-PAGE-VERIFY-001",
        donor_name: "Donatur Pengajuan",
        donor_email: "donatur-pengajuan@example.test",
        proposed_amount: 500_000,
        donation_date: Date.current,
        payment_method: "transfer",
        description: "Pengajuan donasi dari masyarakat",
        status: "pending"
      )
    end

    it "prefills the admin donation form with public request data" do
      login_as(admin)

      get new_donation_management_path(
        donation_request_id: donation_request.id
      )

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Verifikasi Pengajuan Publik")
      expect(response.body).to include(donation_request.request_code)
      expect(response.body).to include(donation_request.donor_name)
      expect(response.body).to include(donation_request.donor_email)
      expect(response.body).to include(donation_request.proposed_amount.to_s)
      expect(response.body).to include(donation_request.donation_date.to_s)
      expect(response.body).to include(donation_request.payment_method)
      expect(response.body).to include(donation_request.description)
    end

    it "does not allow admin to open the verification form for an archived request" do
      login_as(admin)

      result = RecordArchiver.call(
        record: donation_request,
        actor: admin,
        reason: "Pengarsipan pengajuan untuk pengujian"
      )
      expect(result).to be_success

      get new_donation_management_path(
        donation_request_id: donation_request.id
      )

      expect(response).to redirect_to(donation_verifications_path)
      expect(flash[:alert]).to include("Pengajuan tidak ditemukan")
    end

    it "does not confirm an archived request through direct POST" do
      login_as(admin)

      result = RecordArchiver.call(
        record: donation_request,
        actor: admin,
        reason: "Pengarsipan pengajuan untuk pengujian"
      )
      expect(result).to be_success

      expect {
        post "/donation-management",
             params: {
               donation_request_id: donation_request.id,
               donation: valid_attributes.merge(
                 donation_code: "DON-ARCHIVED-REQUEST-001",
                 orphanage_id: orphanage.id
               )
             }
      }.not_to change(Donation, :count)

      expect(response).to redirect_to(donation_verifications_path)
      expect(flash[:alert]).to include("Pengajuan tidak ditemukan")
      expect(donation_request.reload.status).to eq("pending")
      expect(donation_request.donation).to be_nil

      expect(
        DonationRequestEvent.where(
          donation_request: donation_request,
          event_type: "confirmed"
        )
      ).not_to exist
    end

        it "does not allow admin to open the verification form when orphanage is archived" do
      login_as(admin)

      result = RecordArchiver.call(
        record: orphanage,
        actor: admin,
        reason: "Pengarsipan sementara untuk pengujian",
        archive_type: "temporary"
      )

      expect(result).to be_success

      get new_donation_management_path(
        donation_request_id: donation_request.id
      )

      expect(response).to redirect_to(
        donation_verification_path(donation_request)
      )
      expect(flash[:alert]).to include("Panti sedang diarsipkan")
    end

    it "does not confirm a pending request when orphanage is archived, even through direct POST" do
      login_as(admin)

      result = RecordArchiver.call(
        record: orphanage,
        actor: admin,
        reason: "Pengarsipan sementara untuk pengujian",
        archive_type: "temporary"
      )

      expect(result).to be_success

      expect {
        post "/donation-management",
             params: {
               donation_request_id: donation_request.id,
               donation: valid_attributes.merge(
                 donation_code: "DON-ARCHIVED-001",
                 orphanage_id: orphanage.id
               )
             }
      }.not_to change(Donation, :count)

      expect(response).to redirect_to(
        donation_verification_path(donation_request)
      )
      expect(flash[:alert]).to include("Panti sedang diarsipkan")
      expect(donation_request.reload.status).to eq("pending")

      expect(
        DonationRequestEvent.where(
          donation_request: donation_request,
          event_type: "confirmed"
        )
      ).not_to exist
    end

    it "allows admin to confirm a request and create an official donation" do
      login_as(admin)

      expect {
        post "/donation-management",
             params: {
               donation_request_id: donation_request.id,
               donation: {
                 donation_code: "DON-VERIFIED-001",
                 donor_name: "Donatur Telah Diverifikasi",
                 donor_email: donation_request.donor_email,
                 amount: 450_000,
                 donation_date: Date.current,
                 payment_method: "transfer",
                 description: "Donasi telah diperiksa",
                 orphanage_id: other_orphanage.id
               }
             }
      }.to change(Donation, :count).by(1)

      expect(response).to redirect_to(donation_management_path)
      expect(donation_request.reload.status).to eq("confirmed")

      donation = Donation.find_by!(
        donation_request_id: donation_request.id
      )

      expect(donation.donation_code).to eq("DON-VERIFIED-001")
      expect(donation.donor_name).to eq("Donatur Telah Diverifikasi")
      expect(donation.donor_email).to eq(donation_request.donor_email)
      expect(donation.amount).to eq(450_000)
      expect(donation.donation_date).to eq(Date.current)
      expect(donation.payment_method).to eq("transfer")
      expect(donation.description).to eq("Donasi telah diperiksa")
      expect(donation.orphanage_id).to eq(orphanage.id)

      confirmation_event = DonationRequestEvent.find_by!(
        donation_request: donation_request,
        event_type: "confirmed"
      )

      expect(confirmation_event.description).to eq(
        "Pengajuan donasi berhasil dikonfirmasi oleh admin."
      )
    end

        it "rolls back donation and confirmation status when event creation fails" do
      login_as(admin)

      allow(DonationRequestEvent).to receive(:create!).and_raise(
        ActiveRecord::RecordInvalid.new(DonationRequestEvent.new)
      )

      post "/donation-management",
           params: {
             donation_request_id: donation_request.id,
             donation: valid_attributes.merge(
               donation_code: "DON-EVENT-FAIL-001",
               orphanage_id: other_orphanage.id
             )
           }

      expect(response).to have_http_status(:unprocessable_content)

      expect(Donation.where(donation_request_id: donation_request.id)).not_to exist
      expect(donation_request.reload.status).to eq("pending")

      expect(
        DonationRequestEvent.where(
          donation_request: donation_request,
          event_type: "confirmed"
        )
      ).not_to exist
    end

    it "keeps the request pending when donation validation fails" do
      login_as(admin)

      expect {
        post "/donation-management",
             params: {
               donation_request_id: donation_request.id,
               donation: valid_attributes.merge(
                 donation_code: "DON-INVALID-001",
                 amount: 0,
                 orphanage_id: orphanage.id
               )
             }
      }.not_to change(Donation, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(donation_request.reload.status).to eq("pending")
    end

    it "does not allow staff to confirm a public request" do
      post "/login",
           params: {
             email: staff.email,
             password: "TestPassword123!"
           },
           as: :json

      expect(response).to have_http_status(:unauthorized)

      expect {
        post "/donation-management",
             params: {
               donation_request_id: donation_request.id,
               donation: valid_attributes.merge(
                 donation_code: "DON-STAFF-001",
                 orphanage_id: orphanage.id
               )
             }
      }.not_to change(Donation, :count)

      expect(response).to have_http_status(:redirect)
      expect(response).to redirect_to(login_path)
      expect(donation_request.reload.status).to eq("pending")
    end

    it "does not allow an already confirmed request to create another donation" do
      login_as(admin)

      post "/donation-management",
           params: {
             donation_request_id: donation_request.id,
             donation: valid_attributes.merge(
               donation_code: "DON-VERIFIED-002",
               orphanage_id: orphanage.id
             )
           }

      expect(donation_request.reload.status).to eq("confirmed")

      expect {
        post "/donation-management",
             params: {
               donation_request_id: donation_request.id,
               donation: valid_attributes.merge(
                 donation_code: "DON-DUPLICATE-001",
                 orphanage_id: orphanage.id
               )
             }
      }.not_to change(Donation, :count)

      expect(response).to redirect_to(donation_verifications_path)
    end
  end
end
