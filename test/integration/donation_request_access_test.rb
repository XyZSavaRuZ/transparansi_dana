require "test_helper"

class DonationRequestAccessTest < ActionDispatch::IntegrationTest
  setup do
    @orphanage_a = orphanages(:one)
    @orphanage_b = orphanages(:two)

    @staff_a = User.create!(
      name: "Staff Panti A",
      email: "staff-a@example.com",
      password: "StaffTemp-2026!",
      role: "staff",
      orphanage: @orphanage_a
    )

    @request_b = DonationRequest.create!(
      orphanage: @orphanage_b,
      request_code: "REQ-PANTI-B-001",
      donor_name: "Donatur Panti B",
      proposed_amount: 200000,
      status: "pending"
    )
  end

  test "staff cannot access donation request belonging to another orphanage" do
    post login_path, params: {
      email: @staff_a.email,
      password: "StaffTemp-2026!"
    }, as: :json

    assert_response :success

    get donation_request_path(@request_b.id), as: :json

    assert_response :not_found
    assert_equal "not_found", response.parsed_body.dig("error", "code")
  end

  test "staff can access donation request belonging to own orphanage" do
    own_request = DonationRequest.create!(
      orphanage: @orphanage_a,
      request_code: "REQ-PANTI-A-001",
      donor_name: "Donatur Panti A",
      proposed_amount: 150000,
      status: "pending"
    )

    post login_path, params: {
      email: @staff_a.email,
      password: "StaffTemp-2026!"
    }, as: :json

    assert_response :success

    get donation_request_path(own_request.id), as: :json

    assert_response :success
    assert_equal "REQ-PANTI-A-001",
                response.parsed_body.dig("data", "request_code")
  end

  test "staff cannot delete donation request" do
    post login_path, params: {
      email: @staff_a.email,
      password: "StaffTemp-2026!"
    }, as: :json

    assert_response :success

    assert_no_difference("DonationRequest.count") do
      delete donation_request_path(@request_b.id), as: :json
    end

    assert_response :forbidden
    assert_equal "forbidden", response.parsed_body.dig("error", "code")
  end
  test "admin can delete donation request" do
    admin = User.create!(
      name: "Admin Test",
      email: "admin-delete@example.com",
      password: "AdminTemp-2026!",
      role: "admin",
      orphanage: @orphanage_a
    )

    post login_path, params: {
      email: admin.email,
      password: "AdminTemp-2026!"
    }, as: :json

    assert_response :success

    assert_difference("DonationRequest.count", -1) do
      delete donation_request_path(@request_b.id), as: :json
    end

    assert_response :success
    assert_equal "success", response.parsed_body["status"]
  end

  test "unauthenticated user cannot access donation request" do
  get donation_request_path(@request_b.id), as: :json

  assert_response :unauthorized

  json = response.parsed_body
  assert_equal "error", json["status"]
  assert_equal "unauthorized", json.dig("error", "code")
  end

end
