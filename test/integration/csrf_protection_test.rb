
require "test_helper"

class CsrfProtectionTest < ActionDispatch::IntegrationTest
  test "rejects login request with invalid CSRF token" do
    original_setting =
      ActionController::Base.allow_forgery_protection

    begin
      ActionController::Base.allow_forgery_protection = true

      assert_no_difference "User.count" do
        post login_path,
             params: {
               email: "csrf-test@example.com",
               password: "CsrfTemp-2026!"
             },
             headers: {
               "X-CSRF-Token" => "invalid-token"
             },
             as: :json
      end

      assert_response :unprocessable_entity
    ensure
      ActionController::Base.allow_forgery_protection =
        original_setting
    end
  end
end
