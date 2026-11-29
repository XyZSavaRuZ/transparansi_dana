
require "test_helper"

class SessionsTest < ActionDispatch::IntegrationTest
  setup do
    @orphanage = orphanages(:one)

    @user = User.create!(
      name: "Admin Test",
      email: "admin-test@example.com",
      password: "AdminTemp-2026!",
      role: "admin",
      orphanage: @orphanage
    )
  end

  test "login succeeds with correct credentials" do
    post login_path, params: {
      email: "admin-test@example.com",
      password: "AdminTemp-2026!"
    }, as: :json

    assert_response :success
    assert_equal "success", response.parsed_body["status"]
    assert_equal @user.id, response.parsed_body.dig("data", "user_id")
    assert_equal "admin", response.parsed_body.dig("data", "role")
  end

  test "login fails with incorrect password" do
    post login_path, params: {
      email: "admin-test@example.com",
      password: "WrongPassword123!"
    }, as: :json

    assert_response :unauthorized
    assert_equal "unauthorized",
                 response.parsed_body.dig("error", "code")
  end

  test "login fails when email does not exist" do
    post login_path, params: {
      email: "unknown@example.com",
      password: "SomePassword123!"
    }, as: :json

    assert_response :unauthorized
    assert_equal "unauthorized",
                 response.parsed_body.dig("error", "code")
  end

  test "logout succeeds after login" do
    post login_path, params: {
      email: "admin-test@example.com",
      password: "AdminTemp-2026!"
    }, as: :json

    assert_response :success

    delete logout_path, as: :json

    assert_response :success
    assert_equal "success", response.parsed_body["status"]
    assert_equal "Logout berhasil.", response.parsed_body["message"]
  end
end