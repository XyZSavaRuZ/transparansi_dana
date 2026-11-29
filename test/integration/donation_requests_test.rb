require "test_helper"

class DonationRequestsTest < ActionDispatch::IntegrationTest
  setup do
    @orphanage = orphanages(:one)

    @user = User.create!(
    name: "Staff Test",
    email: "staff-test@example.com",
    password: "StaffTemp-2026!",
    role: "staff",
    orphanage: @orphanage
  )

  post login_path, params: {
    email: @user.email,
    password: "StaffTemp-2026!"
  }, as: :json

  assert_response :success
  end

  test "creates donation request successfully" do
    assert_difference(
      ["DonationRequest.count", "DonationRequestEvent.count"], 1
    ) do
      post donation_requests_path, params: {
        donation_request: {
          orphanage_id: @orphanage.id,
          request_code: "REQ-TEST-001",
          donor_name: "Budi",
          donor_email: "budi@example.com",
          proposed_amount: 100000
        }
      }, as: :json
    end

    assert_response :created
    assert_equal "success", response.parsed_body["status"]
    assert_equal "REQ-TEST-001",
                 response.parsed_body.dig("data", "request_code")

    donation_request = DonationRequest.find_by!(
      request_code: "REQ-TEST-001"
    )

    assert_equal 1, donation_request.donation_request_events.count
  end

test "returns 404 when orphanage does not exist" do
  admin = User.create!(
    name: "Admin Test",
    email: "admin-404@example.com",
    password: "AdminTemp-2026!",
    role: "admin",
    orphanage: @orphanage
  )

  post login_path, params: {
    email: admin.email,
    password: "AdminTemp-2026!"
  }, as: :json

  assert_response :success

  assert_no_difference("DonationRequest.count") do
    post donation_requests_path, params: {
      donation_request: {
        orphanage_id: 999999,
        request_code: "REQ-TEST-404",
        donor_name: "Budi",
        proposed_amount: 100000
      }
    }, as: :json
  end

  assert_response :not_found
  assert_equal "not_found", response.parsed_body.dig("error", "code")
end

  test "returns 409 when request code already exists" do
    DonationRequest.create!(
      orphanage: @orphanage,
      request_code: "REQ-DUPLICATE",
      donor_name: "Donatur Lama",
      proposed_amount: 100000,
      status: "pending"
    )

    post donation_requests_path, params: {
      donation_request: {
        orphanage_id: @orphanage.id,
        request_code: "REQ-DUPLICATE",
        donor_name: "Budi",
        proposed_amount: 200000
      }
    }, as: :json

    assert_response :conflict
    assert_equal "conflict",
                 response.parsed_body.dig("error", "code")
  end

  test "returns 422 when proposed amount is invalid" do
    post donation_requests_path, params: {
      donation_request: {
        orphanage_id: @orphanage.id,
        request_code: "REQ-TEST-004",
        donor_name: "Budi",
        proposed_amount: -100000
      }
    }, as: :json

    assert_response :unprocessable_entity
    assert_equal "validation_failed",
                 response.parsed_body.dig("error", "code")
  end

  test "returns 422 when required donor name is missing" do
    post donation_requests_path, params: {
      donation_request: {
        orphanage_id: @orphanage.id,
        request_code: "REQ-MISSING-NAME",
        proposed_amount: 100000
      }
    }, as: :json

    assert_response :unprocessable_entity
    assert_equal "validation_failed",
                 response.parsed_body.dig("error", "code")

    assert_equal 0,
                 DonationRequest.where(
                   request_code: "REQ-MISSING-NAME"
                 ).count
  end

   test "ignores unpermitted status field" do
    assert_difference("DonationRequest.count", 1) do
      post donation_requests_path, params: {
        donation_request: {
          orphanage_id: @orphanage.id,
          request_code: "REQ-UNPERMITTED-STATUS",
          donor_name: "Budi",
          proposed_amount: 100000,
          status: "confirmed"
        }
      }, as: :json
    end

    assert_response :created

    donation_request = DonationRequest.find_by!(
      request_code: "REQ-UNPERMITTED-STATUS"
    )

    assert_equal "pending", donation_request.status
  end

  test "rolls back donation request when event creation fails" do
    original_method = DonationRequestEvent.method(:create!)

    DonationRequestEvent.define_singleton_method(:create!) do |*args, **kwargs|
      raise "Simulated event creation failure"
    end

    assert_no_difference("DonationRequest.count") do
      post donation_requests_path, params: {
        donation_request: {
          orphanage_id: @orphanage.id,
          request_code: "REQ-ROLLBACK-001",
          donor_name: "Budi",
          proposed_amount: 100000
        }
      }, as: :json
    end

    assert_response :internal_server_error

    assert_equal "internal_error",
                 response.parsed_body.dig("error", "code")

    assert_equal 0,
                 DonationRequest.where(
                   request_code: "REQ-ROLLBACK-001"
                 ).count
  ensure
    DonationRequestEvent.define_singleton_method(
      :create!,
      original_method
    )
  end
end
