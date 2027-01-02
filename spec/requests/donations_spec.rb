require "rails_helper"

RSpec.describe "Donations API", type: :request do
  let!(:orphanage) do
    Orphanage.create!(
      name: "Panti Asuhan Donasi A",
      address: "Jl. Donasi A No. 1"
    )
  end

  let!(:other_orphanage) do
    Orphanage.create!(
      name: "Panti Asuhan Donasi B",
      address: "Jl. Donasi B No. 2"
    )
  end

  let!(:admin) do
    User.create!(
      orphanage: orphanage,
      name: "Admin Donasi",
      email: "admin-donasi@example.test",
      password: "TestPassword123!",
      role: "admin"
    )
  end

  let!(:staff) do
    User.create!(
      orphanage: orphanage,
      name: "Staff Donasi",
      email: "staff-donasi@example.test",
      password: "TestPassword123!",
      role: "staff"
    )
  end

  let(:valid_attributes) do
    {
      orphanage_id: orphanage.id,
      donation_code: "DON-TEST-001",
      donor_name: "Donatur Pengujian",
      donor_email: "donatur@example.test",
      amount: 500_000,
      donation_date: Date.current,
      payment_method: "transfer",
      description: "Donasi pengujian"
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

  def create_donation(attributes)
    post "/donations",
         params: { donation: attributes },
         as: :json
  end

  def create_existing_donation(orphanage_record, code)
    Donation.create!(
      orphanage: orphanage_record,
      donation_code: code,
      donor_name: "Donatur Lama",
      amount: 750_000,
      donation_date: Date.current,
      payment_method: "transfer"
    )
  end

  describe "POST /donations" do
    it "allows admin to create a donation" do
      login_as(admin)

      expect {
        create_donation(valid_attributes)
      }.to change(Donation, :count).by(1)

      expect(response).to have_http_status(:created)

      body = JSON.parse(response.body)

      expect(body["status"]).to eq("success")
      expect(body.dig("data", "donation_code")).to eq("DON-TEST-001")
    end

    it "rejects an unknown orphanage for admin" do
      login_as(admin)

      attributes = valid_attributes.merge(
        orphanage_id: -1
      )

      expect {
        create_donation(attributes)
      }.not_to change(Donation, :count)

      expect(response).to have_http_status(:not_found)
    end

    it "rejects duplicate donation codes" do
      login_as(admin)
      create_existing_donation(orphanage, "DON-TEST-001")

      expect {
        create_donation(valid_attributes)
      }.not_to change(Donation, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end

    it "rejects an invalid donation amount" do
      login_as(admin)

      attributes = valid_attributes.merge(amount: 0)

      expect {
        create_donation(attributes)
      }.not_to change(Donation, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end

    it "rejects staff login and donation creation" do
      expect {
        post "/login",
             params: {
               email: staff.email,
               password: "TestPassword123!"
             },
             as: :json
      }.not_to change(Donation, :count)

      expect(response).to have_http_status(:unauthorized)

      expect {
        create_donation(valid_attributes)
      }.not_to change(Donation, :count)

      expect(response).to have_http_status(:unauthorized)
    end

    it "rejects unauthenticated requests" do
      expect {
        create_donation(valid_attributes)
      }.not_to change(Donation, :count)

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "GET /donations" do
    let!(:own_donation) do
      create_existing_donation(orphanage, "DON-OWN-001")
    end

    let!(:other_donation) do
      create_existing_donation(other_orphanage, "DON-OTHER-001")
    end

    it "allows admin to see donations from all orphanages" do
      login_as(admin)

      get "/donations", as: :json

      expect(response).to have_http_status(:ok)

      body = JSON.parse(response.body)
      codes = body.fetch("data").map { |item| item["donation_code"] }

      expect(codes).to include(
        own_donation.donation_code,
        other_donation.donation_code
      )
    end

    it "excludes archived donations from the list" do
      login_as(admin)

      archived_donation = create_existing_donation(
        orphanage,
        "DON-ARCHIVED-LIST"
      )

      result = RecordArchiver.call(
        record: archived_donation,
        actor: admin,
        reason: "Pengujian arsip."
      )
      expect(result).to be_success

      get "/donations", as: :json

      expect(response).to have_http_status(:ok)
      codes = JSON.parse(response.body).fetch("data").map {
        |item| item["donation_code"]
      }

      expect(codes).not_to include("DON-ARCHIVED-LIST")
    end

    it "rejects staff access to the donations list" do
      post "/login",
           params: {
             email: staff.email,
             password: "TestPassword123!"
           },
           as: :json

      expect(response).to have_http_status(:unauthorized)

      get "/donations", as: :json

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "GET /donations/:id" do
    let!(:own_donation) do
      create_existing_donation(orphanage, "DON-SHOW-OWN")
    end

    let!(:other_donation) do
      create_existing_donation(other_orphanage, "DON-SHOW-OTHER")
    end

    it "does not expose an archived donation" do
      login_as(admin)

      result = RecordArchiver.call(
        record: own_donation,
        actor: admin,
        reason: "Pengujian arsip."
      )
      expect(result).to be_success

      get "/donations/#{own_donation.id}", as: :json

      expect(response).to have_http_status(:not_found)
    end

    it "rejects staff access to a donation" do
      post "/login",
           params: {
             email: staff.email,
             password: "TestPassword123!"
           },
           as: :json

      expect(response).to have_http_status(:unauthorized)

      get "/donations/#{own_donation.id}", as: :json

      expect(response).to have_http_status(:unauthorized)
    end

    it "rejects staff access to another orphanage donation" do
      post "/login",
           params: {
             email: staff.email,
             password: "TestPassword123!"
           },
           as: :json

      expect(response).to have_http_status(:unauthorized)

      get "/donations/#{other_donation.id}", as: :json

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "PATCH /donations/:id" do
    let!(:donation) do
      create_existing_donation(orphanage, "DON-UPDATE-001")
    end

    it "allows admin to update a donation" do
      login_as(admin)

      patch "/donations/#{donation.id}",
            params: {
              donation: {
                donor_name: "Donatur Diperbarui"
              }
            },
            as: :json

      expect(response).to have_http_status(:ok)
      expect(donation.reload.donor_name).to eq("Donatur Diperbarui")
    end

    it "does not allow admin to update an archived donation" do
      login_as(admin)

      result = RecordArchiver.call(
        record: donation,
        actor: admin,
        reason: "Pengujian arsip."
      )
      expect(result).to be_success

      expect {
        patch "/donations/#{donation.id}",
              params: {
                donation: {
                  donor_name: "Perubahan Tidak Sah"
                }
              },
              as: :json
      }.not_to change { donation.reload.donor_name }

      expect(response).to have_http_status(:not_found)
      expect(donation.reload.donor_name).to eq("Donatur Lama")
      expect(donation.deleted_at).to be_present
    end

    it "rejects staff from updating a donation" do
      post "/login",
           params: {
             email: staff.email,
             password: "TestPassword123!"
           },
           as: :json

      expect(response).to have_http_status(:unauthorized)

      expect {
        patch "/donations/#{donation.id}",
              params: {
                donation: {
                  donor_name: "Perubahan Tidak Sah"
                }
              },
              as: :json
      }.not_to change { donation.reload.donor_name }

      expect(response).to have_http_status(:unauthorized)
      expect(donation.reload.donor_name).to eq("Donatur Lama")
    end
  end

  describe "DELETE /donations/:id" do
    let!(:donation) do
      create_existing_donation(orphanage, "DON-DELETE-001")
    end

    it "archives a donation and records an audit event" do
      login_as(admin)

      expect {
        delete "/donations/#{donation.id}",
              params: { reason: "Koreksi administrasi donasi." },
              as: :json
      }.not_to change(Donation, :count)

      expect(response).to have_http_status(:ok)
      expect(donation.reload.deleted_at).to be_present
      expect(donation.deleted_by_id).to eq(admin.id)
      expect(donation.deletion_reason).to eq("Koreksi administrasi donasi.")

      event = AuditEvent.find_by(
        auditable: donation,
        action: "archived"
      )

      expect(event).to be_present
      expect(event.actor).to eq(admin)
    end

    it "rejects staff from deleting a donation" do
      post "/login",
           params: {
             email: staff.email,
             password: "TestPassword123!"
           },
           as: :json

      expect(response).to have_http_status(:unauthorized)

      expect {
        delete "/donations/#{donation.id}", as: :json
      }.not_to change(Donation, :count)

      expect(response).to have_http_status(:unauthorized)
      expect(Donation.exists?(donation.id)).to be(true)
    end
  end
end
