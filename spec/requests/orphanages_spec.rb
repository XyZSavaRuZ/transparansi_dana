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

    it "does not allow public visitors to delete an orphanage" do
      expect {
        delete "/orphanages/#{orphanage.id}"
      }.not_to change(Orphanage, :count)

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
      expect(response.body).to include("Hapus Data")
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

    it "allows admin to delete an orphanage" do
      expect {
        delete "/orphanages/#{other_orphanage.id}"
      }.to change(Orphanage, :count).by(-1)

      expect(response).to redirect_to(orphanages_path)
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
