require "rails_helper"

RSpec.describe "Orphanages access control", type: :request do
  let!(:orphanage) do
    Orphanage.create!(
      name: "Panti Asuhan A",
      address: "Jl. Panti A No. 1"
    )
  end

  let!(:other_orphanage) do
    Orphanage.create!(
      name: "Panti Asuhan B",
      address: "Jl. Panti B No. 2"
    )
  end

  let!(:admin) do
    User.create!(
      orphanage: orphanage,
      name: "Admin Pengujian",
      email: "admin-orphanage@example.test",
      password: "TestPassword123!",
      role: "admin"
    )
  end

  let!(:staff) do
    User.create!(
      orphanage: orphanage,
      name: "Staff Pengujian",
      email: "staff-orphanage@example.test",
      password: "TestPassword123!",
      role: "staff"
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

  describe "public access" do
    it "displays all orphanages without login" do
      get "/orphanages"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Panti Asuhan A")
      expect(response.body).to include("Panti Asuhan B")
      expect(response.body).not_to include("Tambah Data Panti")
      expect(response.body).not_to include("Hapus Data")
    end

    it "allows public visitors to view orphanage details" do
      get "/orphanages/#{orphanage.id}"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Panti Asuhan A")
    end

    it "allows public visitors to view another orphanage" do
      get "/orphanages/#{other_orphanage.id}"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Panti Asuhan B")
    end

    it "does not allow public visitors to open the new form" do
      get "/orphanages/new"

      expect(response).to redirect_to(login_path)
    end

    it "does not allow public visitors to create an orphanage" do
      expect {
        post "/orphanages",
             params: {
               orphanage: {
                 name: "Panti Tidak Diizinkan",
                 address: "Jl. Terlarang"
               }
             }
      }.not_to change(Orphanage, :count)

      expect(response).to redirect_to(login_path)
    end

    it "does not allow public visitors to archive an orphanage" do
      expect {
        post "/orphanages/#{orphanage.id}/archive",
             params: {
               archive_type: "temporary",
               reason: "Pengujian akses publik"
             }
      }.not_to change { orphanage.reload.deleted_at }

      expect(response).to redirect_to(login_path)
    end
  end

  describe "admin access" do
    before do
      login_as(admin)
    end

    it "displays all orphanages and admin actions" do
      get "/orphanages"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Panti Asuhan A")
      expect(response.body).to include("Panti Asuhan B")
      expect(response.body).to include("Tambah Data Panti")
      expect(response.body).to include("Arsipkan Panti")
      expect(response.body).to include("Lihat Arsip Panti")
    end

    it "allows admin to open the new orphanage form" do
      get "/orphanages/new"

      expect(response).to have_http_status(:ok)
    end

    it "allows admin to view another orphanage" do
      get "/orphanages/#{other_orphanage.id}"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Panti Asuhan B")
    end

    it "allows admin to create an orphanage" do
      expect {
        post "/orphanages",
             params: {
               orphanage: {
                 name: "Panti Asuhan C",
                 address: "Jl. Panti C No. 3"
               }
             }
      }.to change(Orphanage, :count).by(1)

      expect(response).to redirect_to(orphanages_path)
    end

    it "allows admin to archive an orphanage temporarily" do
      expect {
        post "/orphanages/#{other_orphanage.id}/archive",
             params: {
               archive_type: "temporary",
               reason: "Panti sedang tidak beroperasi sementara."
             }
      }.to change { other_orphanage.reload.deleted_at }.from(nil)

      expect(response).to redirect_to(orphanages_path)
      expect(Orphanage.exists?(other_orphanage.id)).to be(true)
      expect(other_orphanage.reload.archive_type).to eq("temporary")
    end

    it "displays archived orphanages in the archive list" do
      result = RecordArchiver.call(
        record: other_orphanage,
        actor: admin,
        reason: "Pengujian daftar arsip",
        archive_type: "temporary"
      )

      expect(result).to be_success

      get orphanage_archives_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Panti Asuhan B")
      expect(response.body).to include("Sementara")
      expect(response.body).to include("Pengujian daftar arsip")
    end

    it "allows admin to restore a temporarily archived orphanage" do
      RecordArchiver.call(
        record: other_orphanage,
        actor: admin,
        reason: "Pengujian pemulihan",
        archive_type: "temporary"
      )

      expect {
        post "/orphanages/#{other_orphanage.id}/restore",
             params: {
               reason: "Panti sudah kembali beroperasi."
             }
      }.to change { other_orphanage.reload.deleted_at }.to(nil)

      expect(response).to redirect_to(orphanage_archives_path)
      expect(other_orphanage.reload.archive_type).to be_nil
      expect(
        AuditEvent.where(
          auditable: other_orphanage,
          action: "restored",
          actor: admin
        ).count
      ).to eq(1)
    end

    it "does not allow admin to restore a permanently archived orphanage" do
      RecordArchiver.call(
        record: other_orphanage,
        actor: admin,
        reason: "Panti sudah tidak beroperasi.",
        archive_type: "permanent"
      )

      expect {
        post "/orphanages/#{other_orphanage.id}/restore",
             params: {
               reason: "Percobaan pemulihan arsip permanen."
             }
      }.not_to change { other_orphanage.reload.deleted_at }

      expect(response).to redirect_to(orphanage_archives_path)
      expect(other_orphanage.reload.archive_type).to eq("permanent")
    end
  end

  describe "staff account" do
    it "does not allow staff to log in" do
      post "/login",
           params: {
             email: staff.email,
             password: "TestPassword123!"
           },
           as: :json

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
