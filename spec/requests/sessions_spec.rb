require "rails_helper"

RSpec.describe "Sessions", type: :request do
  let!(:orphanage) do
    Orphanage.create!(
      name: "Panti Asuhan Sessions",
      address: "Jl. Sessions No. 1"
    )
  end

  let!(:user) do
    User.create!(
      orphanage: orphanage,
      name: "User Sessions",
      email: "user-sessions@example.test",
      password: "TestPassword123!",
      role: "admin"
    )
  end

  def login_as_user
    post "/login",
         params: {
           email: user.email,
           password: "TestPassword123!"
         },
         as: :json

    expect(response).to have_http_status(:ok)
  end

    describe "POST /login" do
    it "rejects users with staff role even when the password is correct" do
      staff_user = User.create!(
        orphanage: orphanage,
        name: "Staff Sessions",
        email: "staff-sessions@example.test",
        password: "TestPassword123!",
        role: "staff"
      )

      post "/login",
           params: {
             email: staff_user.email,
             password: "TestPassword123!"
           },
           as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(JSON.parse(response.body)).to include(
        "status" => "error"
      )
      expect(session[:user_id]).to be_nil
    end
  end

  describe "DELETE /logout" do
    it "redirects HTML users to login after logout" do
      login_as_user

      delete "/logout"

      expect(response).to redirect_to(login_path)
      expect(user.reload.auth_version).to eq(1)

      get "/dashboard"

      expect(response).to redirect_to(login_path)
    end

    it "returns JSON success for JSON logout requests" do
      login_as_user

      delete "/logout", as: :json

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)).to include(
        "status" => "success",
        "message" => "Logout berhasil."
      )
      expect(user.reload.auth_version).to eq(1)
    end
  end
end
