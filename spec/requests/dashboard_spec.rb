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
  end
end
