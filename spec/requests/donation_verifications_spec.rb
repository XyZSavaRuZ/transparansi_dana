require "rails_helper"

RSpec.describe "DonationVerifications", type: :request do
  let!(:orphanage) do
    Orphanage.create!(
      name: "Panti Verifikasi",
      address: "Jl. Verifikasi No. 1"
    )
  end

  let!(:admin) do
    User.create!(
      orphanage: orphanage,
      name: "Admin Verifikasi",
      email: "admin-verifikasi@example.test",
      password: "TestPassword123!",
      role: "admin"
    )
  end

  let!(:staff) do
    User.create!(
      orphanage: orphanage,
      name: "Staff Verifikasi",
      email: "staff-verifikasi@example.test",
      password: "TestPassword123!",
      role: "staff"
    )
  end

  let(:donation_request) do
    DonationRequest.create!(
      orphanage: orphanage,
      request_code: "REQ-REJECT-001",
      donor_name: "Donatur Penolakan",
      donor_email: "donatur-reject@example.test",
      proposed_amount: 300_000,
      donation_date: Date.current,
      payment_method: "transfer",
      description: "Pengajuan untuk pengujian penolakan",
      status: "pending"
    )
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

  describe "GET /donation-verifications" do
    it "allows admin to view pending requests" do
      login_as(admin)
      request = donation_request

      get donation_verifications_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(request.request_code)
    end

    it "does not list archived pending requests" do
      login_as(admin)
      archived_request = donation_request
      result = RecordArchiver.call(
        record: archived_request,
        actor: admin,
        reason: "Pengarsipan untuk pengujian verifikasi"
      )
      expect(result).to be_success

      get donation_verifications_path

      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include(archived_request.request_code)
    end

    it "rejects staff login and redirects staff from verification requests" do
      post "/login",
           params: {
             email: staff.email,
             password: "TestPassword123!"
           },
           as: :json

      expect(response).to have_http_status(:unauthorized)

      get donation_verifications_path

      expect(response).to redirect_to(login_path)
    end

    it "redirects unauthenticated users to login" do
      get donation_verifications_path

      expect(response).to redirect_to(login_path)
    end
  end


  describe "GET /donation-verifications/:id" do
    it "does not allow admin to open an archived request" do
      login_as(admin)
      archived_request = donation_request
      result = RecordArchiver.call(
        record: archived_request,
        actor: admin,
        reason: "Pengarsipan untuk pengujian verifikasi"
      )
      expect(result).to be_success

      get donation_verification_path(archived_request)

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "POST /donation-verifications/:id/reject" do
    let(:rejection_reason) do
      "Dokumen pendukung tidak valid."
    end

    let(:rejection_params) do
      { rejection_reason: rejection_reason }
    end

    it "allows admin to reject a pending request and records its event" do
      login_as(admin)
      request = donation_request

      expect {
        post reject_donation_verification_path(request),
             params: rejection_params
      }.to change(DonationRequestEvent, :count).by(1)
       .and change(Donation, :count).by(0)

      expect(response).to redirect_to(donation_verifications_path)
      expect(request.reload.status).to eq("rejected")

      event = request.donation_request_events.find_by!(
        event_type: "rejected"
      )

      expect(event.description).to include(rejection_reason)
    end

    it "does not reject a request without a reason" do
      login_as(admin)
      request = donation_request

      expect {
        post reject_donation_verification_path(request),
             params: { rejection_reason: "   " }
      }.not_to change(DonationRequestEvent, :count)

      expect(response).to redirect_to(donation_verification_path(request))
      expect(request.reload.status).to eq("pending")
    end

    it "does not allow staff to reject a request" do
      request = donation_request

      post "/login",
           params: {
             email: staff.email,
             password: "TestPassword123!"
           },
           as: :json

      expect(response).to have_http_status(:unauthorized)

      expect {
        post reject_donation_verification_path(request),
             params: rejection_params
      }.not_to change(DonationRequestEvent, :count)

      expect(response).to redirect_to(login_path)
      expect(request.reload.status).to eq("pending")
    end

    it "does not allow unauthenticated users to reject a request" do
      request = donation_request

      post reject_donation_verification_path(request),
           params: rejection_params

      expect(response).to redirect_to(login_path)
      expect(request.reload.status).to eq("pending")
    end

    it "does not reject an archived request" do
      login_as(admin)
      archived_request = donation_request
      result = RecordArchiver.call(
        record: archived_request,
        actor: admin,
        reason: "Pengarsipan untuk pengujian verifikasi"
      )
      expect(result).to be_success

      expect {
        post reject_donation_verification_path(archived_request),
             params: rejection_params
      }.not_to change(DonationRequestEvent, :count)

      expect(response).to have_http_status(:not_found)
      expect(archived_request.reload.status).to eq("pending")
    end

    it "does not reject an already processed request again" do
      login_as(admin)
      request = donation_request

      request.update!(status: "confirmed")

      expect {
        post reject_donation_verification_path(request),
             params: rejection_params
      }.not_to change(DonationRequestEvent, :count)

      expect(request.reload.status).to eq("confirmed")
    end

    it "does not create an official donation when rejecting a request" do
      login_as(admin)
      request = donation_request

      expect {
        post reject_donation_verification_path(request),
             params: rejection_params
      }.not_to change(Donation, :count)

      expect(request.reload.donation).to be_nil
    end

    it "rolls back rejection when event creation fails" do
      login_as(admin)
      request = donation_request

      allow(DonationRequestEvent).to receive(:create!).and_raise(
        ActiveRecord::RecordInvalid.new(DonationRequestEvent.new)
      )

      post reject_donation_verification_path(request),
           params: rejection_params

      expect(response).to redirect_to(donation_verification_path(request))
      expect(request.reload.status).to eq("pending")
      expect(
        request.donation_request_events.where(event_type: "rejected")
      ).not_to exist
      expect(request.donation).to be_nil
    end
  end
end
