require "rails_helper"

RSpec.describe "Dashboard", type: :request do
  let!(:orphanage) do
    Orphanage.create!(
      name: "Panti Asuhan Dashboard",
      address: "Jl. Dashboard No. 1"
    )
  end

  let!(:admin) do
    User.create!(
      orphanage: orphanage,
      name: "Admin Dashboard",
      email: "admin-dashboard@example.test",
      password: "TestPassword123!",
      role: "admin"
    )
  end

  before do
    post "/login",
         params: {
           email: admin.email,
           password: "TestPassword123!"
         },
         as: :json

    expect(response).to have_http_status(:ok)
  end

  describe "GET /dashboard" do
    it "returns http success for authenticated admin" do
      get "/dashboard"

      expect(response).to have_http_status(:success)
    end

    it "excludes archived requests from dashboard statistics and recent list" do
      active_request = DonationRequest.create!(
        orphanage: orphanage,
        request_code: "REQ-DASH-ACTIVE",
        donor_name: "Donatur Aktif",
        donor_email: "aktif@example.test",
        proposed_amount: 300_000
      )

      archived_request = DonationRequest.create!(
        orphanage: orphanage,
        request_code: "REQ-DASH-ARCHIVED",
        donor_name: "Donatur Terarsip",
        donor_email: "arsip@example.test",
        proposed_amount: 900_000
      )

      result = RecordArchiver.call(
        record: archived_request,
        actor: admin,
        reason: "Pengarsipan untuk pengujian dashboard"
      )
      expect(result).to be_success

      get "/dashboard"

      expect(response).to have_http_status(:success)
      expect(response.body).to include(active_request.request_code)
      expect(response.body).not_to include(archived_request.request_code)
      expect(response.body).to include("1</strong>")
      expect(response.body).to include("Rp 300.000")
      expect(response.body).not_to include("Rp 1.200.000")
    end
  end
end
