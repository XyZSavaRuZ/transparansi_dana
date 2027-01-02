require 'rails_helper'

RSpec.describe "DonationRequests API", type: :request do
  let!(:orphanage) do
    Orphanage.create!(
      name: "Panti Asuhan Uji",
      address: "Jl. Pengujian No. 1"
    )
  end

  let!(:admin) do
    User.create!(
      orphanage: orphanage,
      name: "Admin Pengujian",
      email: "admin-test@example.test",
      password: "TestPassword123!",
      role: "admin"
    )
  end

  let(:valid_attributes) do
    {
      orphanage_id: orphanage.id,
      request_code: "REQ-TEST-001",
      donor_name: "Donatur Uji",
      donor_email: "donatur-test@example.test",
      proposed_amount: 500_000
    }
  end

  def authenticate_admin
    post "/login",
         params: {
           email: admin.email,
           password: "TestPassword123!"
         },
         as: :json

    expect(response).to have_http_status(:ok)
  end

  def create_donation_request(attributes)
    post "/donation_requests",
         params: { donation_request: attributes },
         as: :json
  end

  describe "POST /donation_requests" do
    it "correlates request and domain event logs with the same request_id" do
      authenticate_admin

      log_lines = []

      allow(Rails.logger).to receive(:info).and_wrap_original do |original, *args, **kwargs, &block|
        message = args.first

        if message.is_a?(String) && message.start_with?("{")
          log_lines << message
        end

        original.call(*args, **kwargs, &block)
      end

      create_donation_request(valid_attributes)

      expect(response).to have_http_status(:created)

      request_id = response.headers["X-Request-Id"]

      events = log_lines.filter_map do |line|
        JSON.parse(line)
      rescue JSON::ParserError
        nil
      end

      request_event = events.find do |event|
        event["event"] == "request_received"
      end

      domain_event = events.find do |event|
        event["event"] == "donation_request_created"
      end

      expect(request_event).not_to be_nil
      expect(domain_event).not_to be_nil

      expect(request_event["request_id"]).to eq(request_id)
      expect(domain_event["request_id"]).to eq(request_id)
    end

    it "creates a donation request successfully" do
      authenticate_admin

      expect {
        create_donation_request(valid_attributes)
      }.to change(DonationRequest, :count).by(1)
       .and change(DonationRequestEvent, :count).by(1)

      expect(response).to have_http_status(:created)

      body = JSON.parse(response.body)

      expect(body["status"]).to eq("success")
      expect(body["data"]["request_code"]).to eq("REQ-TEST-001")
      expect(body["data"]["donor_name"]).to eq("Donatur Uji")
      expect(body["data"]["status"]).to eq("pending")
    end

    it "rejects duplicate request codes" do
      authenticate_admin

      DonationRequest.create!(valid_attributes)

      expect {
        create_donation_request(valid_attributes)
      }.not_to change(DonationRequest, :count)

      expect(response).to have_http_status(:conflict)

      body = JSON.parse(response.body)

      expect(body.dig("error", "code")).to eq("conflict")
    end

    it "rejects an unknown orphanage" do
      authenticate_admin

      attributes = valid_attributes.merge(
        orphanage_id: orphanage.id + 1
      )

      expect {
        create_donation_request(attributes)
      }.not_to change(DonationRequest, :count)

      expect(response).to have_http_status(:not_found)

      body = JSON.parse(response.body)

      expect(body.dig("error", "code")).to eq("not_found")
    end

    it "rejects an empty donor name" do
      authenticate_admin

      attributes = valid_attributes.merge(donor_name: "")

      expect {
        create_donation_request(attributes)
      }.not_to change(DonationRequest, :count)

      expect(response).to have_http_status(:unprocessable_content)

      body = JSON.parse(response.body)

      expect(body.dig("error", "code")).to eq("validation_failed")
    end

    it "rejects a zero proposed amount" do
      authenticate_admin

      attributes = valid_attributes.merge(proposed_amount: 0)

      expect {
        create_donation_request(attributes)
      }.not_to change(DonationRequest, :count)

      expect(response).to have_http_status(:unprocessable_content)

      body = JSON.parse(response.body)

      expect(body.dig("error", "code")).to eq("validation_failed")
    end

    it "rejects unauthenticated requests" do
      expect {
        create_donation_request(valid_attributes)
      }.not_to change(DonationRequest, :count)

      expect(response).to have_http_status(:unauthorized)

      body = JSON.parse(response.body)

      expect(body.dig("error", "code")).to eq("unauthorized")
    end
  end


  describe "GET /donation_requests" do
    let!(:archived_request) do
      DonationRequest.create!(
        orphanage: orphanage,
        request_code: "REQ-ARCHIVED-LIST",
        donor_name: "Donatur Arsip",
        proposed_amount: 250_000,
        status: "pending"
      )
    end

    it "excludes archived requests from the list" do
      authenticate_admin

      result = RecordArchiver.call(
        record: archived_request,
        actor: admin,
        reason: "Pengujian arsip."
      )
      expect(result).to be_success

      get "/donation_requests", as: :json

      expect(response).to have_http_status(:ok)
      codes = JSON.parse(response.body).fetch("data").map {
        |item| item["request_code"]
      }
      expect(codes).not_to include("REQ-ARCHIVED-LIST")
    end
  end

  describe "Admin-only access" do
    let!(:staff) do
      User.create!(
        orphanage: orphanage,
        name: "Staf Panti A",
        email: "staff-a@example.test",
        password: "TestPassword123!",
        role: "staff"
      )
    end

    let!(:other_orphanage) do
      Orphanage.create!(
        name: "Panti Asuhan B",
        address: "Jl. Panti B No. 2"
      )
    end

    let!(:other_donation_request) do
      DonationRequest.create!(
        orphanage: other_orphanage,
        request_code: "REQ-OTHER-001",
        donor_name: "Donatur Panti B",
        proposed_amount: 750_000,
        status: "pending"
      )
    end

    it "rejects staff login and internal API access" do
      post "/login",
           params: {
             email: staff.email,
             password: "TestPassword123!"
           },
           as: :json

      expect(response).to have_http_status(:unauthorized)

      get "/donation_requests", as: :json

      expect(response).to have_http_status(:unauthorized)
    end

    it "allows admin to access another orphanage's request" do
      post "/login",
           params: {
             email: admin.email,
             password: "TestPassword123!"
           },
           as: :json

      expect(response).to have_http_status(:ok)

      get "/donation_requests/#{other_donation_request.id}",
          as: :json

      expect(response).to have_http_status(:ok)

      body = JSON.parse(response.body)
      expect(body.dig("data", "request_code")).to eq("REQ-OTHER-001")
    end
  end

  describe "GET /donation_requests/:id" do
    let!(:archived_request) do
      DonationRequest.create!(
        orphanage: orphanage,
        request_code: "REQ-ARCHIVED-SHOW",
        donor_name: "Donatur Arsip",
        proposed_amount: 250_000,
        status: "pending"
      )
    end

    it "does not expose an archived request" do
      authenticate_admin

      result = RecordArchiver.call(
        record: archived_request,
        actor: admin,
        reason: "Pengujian arsip."
      )
      expect(result).to be_success

      get "/donation_requests/#{archived_request.id}", as: :json

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "PATCH /donation_requests/:id" do
    let!(:archived_request) do
      DonationRequest.create!(
        orphanage: orphanage,
        request_code: "REQ-ARCHIVED-UPDATE",
        donor_name: "Donatur Lama",
        proposed_amount: 250_000,
        status: "pending"
      )
    end

    it "does not allow admin to update an archived request" do
      authenticate_admin

      result = RecordArchiver.call(
        record: archived_request,
        actor: admin,
        reason: "Pengujian arsip."
      )
      expect(result).to be_success

      expect {
        patch "/donation_requests/#{archived_request.id}",
              params: {
                donation_request: { donor_name: "Perubahan Tidak Sah" }
              },
              as: :json
      }.not_to change { archived_request.reload.donor_name }

      expect(response).to have_http_status(:not_found)
      expect(archived_request.reload.donor_name).to eq("Donatur Lama")
      expect(archived_request.deleted_at).to be_present
    end
  end

  describe "DELETE /donation_requests/:id" do
    let!(:staff) do
      User.create!(
        orphanage: orphanage,
        name: "Staf Pengujian",
        email: "staff-delete@example.test",
        password: "TestPassword123!",
        role: "staff"
      )
    end

    let!(:donation_request) do
      DonationRequest.create!(
        orphanage: orphanage,
        request_code: "REQ-DELETE-001",
        donor_name: "Donatur Uji Hapus",
        proposed_amount: 500_000,
        status: "pending"
      )
    end

    it "does not allow staff to delete a donation request" do
      post "/login",
           params: {
             email: staff.email,
             password: "TestPassword123!"
           },
           as: :json

      expect(response).to have_http_status(:unauthorized)

      expect {
        delete "/donation_requests/#{donation_request.id}",
               as: :json
      }.not_to change(DonationRequest, :count)

      expect(response).to have_http_status(:unauthorized)
      expect(DonationRequest.exists?(donation_request.id)).to be(true)
    end

    it "archives a donation request and records an audit event" do
      authenticate_admin

      expect {
        delete "/donation_requests/#{donation_request.id}",
              params: { reason: "Pengajuan diarsipkan untuk koreksi administrasi." },
              as: :json
      }.not_to change(DonationRequest, :count)

      expect(response).to have_http_status(:ok)

      donation_request.reload

      expect(donation_request.deleted_at).to be_present
      expect(donation_request.deleted_by_id).to eq(admin.id)
      expect(donation_request.deletion_reason)
        .to eq("Pengajuan diarsipkan untuk koreksi administrasi.")
      expect(donation_request.status).to eq("pending")

      event = AuditEvent.find_by(
        auditable: donation_request,
        action: "archived"
      )

      expect(event).to be_present
      expect(event.actor).to eq(admin)
    end
  end

end
