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


  test "admin can update donation request successfully" do
    orphanage = orphanages(:one)

    admin = User.create!(
      name: "Admin Update Test",
      email: "admin-update@example.com",
      password: "AdminTemp-2026!",
      role: "admin",
      orphanage: orphanage
    )

    donation_request = DonationRequest.create!(
      orphanage: orphanage,
      request_code: "REQ-UPDATE-001",
      donor_name: "Donatur Lama",
      proposed_amount: 100000,
      status: "pending"
    )

    post login_path, params: {
      email: admin.email,
      password: "AdminTemp-2026!"
    }, as: :json

    assert_response :success

    patch donation_request_path(donation_request.id), params: {
      donation_request: {
        donor_name: "Donatur Baru",
        proposed_amount: 250000
      }
    }, as: :json

    assert_response :success

    body = response.parsed_body

    assert_equal "success", body["status"]
    assert_equal "Donatur Baru", body.dig("data", "donor_name")
    assert_equal "250000.0", body.dig("data", "proposed_amount")

    donation_request.reload

    assert_equal "Donatur Baru", donation_request.donor_name
    assert_equal 250000, donation_request.proposed_amount
  end


  test "returns 409 when updating with duplicate request code" do
    orphanage = orphanages(:one)

    admin = User.create!(
      name: "Admin Conflict Test",
      email: "admin-conflict@example.com",
      password: "AdminTemp-2026!",
      role: "admin",
      orphanage: orphanage
    )

    first_request = DonationRequest.create!(
      orphanage: orphanage,
      request_code: "REQ-CONFLICT-001",
      donor_name: "Donatur Pertama",
      proposed_amount: 100000,
      status: "pending"
    )

    second_request = DonationRequest.create!(
      orphanage: orphanage,
      request_code: "REQ-CONFLICT-002",
      donor_name: "Donatur Kedua",
      proposed_amount: 200000,
      status: "pending"
    )

    post login_path, params: {
      email: admin.email,
      password: "AdminTemp-2026!"
    }, as: :json

    assert_response :success

    patch donation_request_path(second_request.id), params: {
      donation_request: {
        request_code: first_request.request_code
      }
    }, as: :json

    assert_response :conflict

    body = response.parsed_body
    assert_equal "conflict", body.dig("error", "code")

    assert_equal "REQ-CONFLICT-002", second_request.reload.request_code
  end


  test "returns 422 when updating with invalid proposed amount" do
    orphanage = orphanages(:one)

    admin = User.create!(
      name: "Admin Validation Test",
      email: "admin-validation@example.com",
      password: "AdminTemp-2026!",
      role: "admin",
      orphanage: orphanage
    )

    donation_request = DonationRequest.create!(
      orphanage: orphanage,
      request_code: "REQ-UPDATE-INVALID",
      donor_name: "Donatur Valid",
      proposed_amount: 100000,
      status: "pending"
    )

    post login_path, params: {
      email: admin.email,
      password: "AdminTemp-2026!"
    }, as: :json

    assert_response :success

    patch donation_request_path(donation_request.id), params: {
      donation_request: {
        proposed_amount: -50000
      }
    }, as: :json

    assert_response :unprocessable_entity

    body = response.parsed_body

    assert_equal "validation_failed", body.dig("error", "code")
    assert_equal 100000, donation_request.reload.proposed_amount
  end


  test "staff cannot update donation request from another orphanage" do
    orphanage_a = orphanages(:one)
    orphanage_b = orphanages(:two)

    staff = User.create!(
      name: "Staff Update Test",
      email: "staff-update@example.com",
      password: "StaffTemp-2026!",
      role: "staff",
      orphanage: orphanage_a
    )

    donation_request = DonationRequest.create!(
      orphanage: orphanage_b,
      request_code: "REQ-STAFF-UPDATE",
      donor_name: "Donatur Panti B",
      proposed_amount: 200000,
      status: "pending"
    )

    post login_path, params: {
      email: staff.email,
      password: "StaffTemp-2026!"
    }, as: :json

    assert_response :success

    patch donation_request_path(donation_request.id), params: {
      donation_request: {
        donor_name: "Nama yang Tidak Diizinkan"
      }
    }, as: :json

    assert_response :not_found

    body = response.parsed_body
    assert_equal "not_found", body.dig("error", "code")

    assert_equal "Donatur Panti B", donation_request.reload.donor_name
  end


  test "ignores unpermitted fields when updating donation request" do
    orphanage_a = orphanages(:one)
    orphanage_b = orphanages(:two)

    admin = User.create!(
      name: "Admin Strong Params Test",
      email: "admin-strong-params@example.com",
      password: "AdminTemp-2026!",
      role: "admin",
      orphanage: orphanage_a
    )

    donation_request = DonationRequest.create!(
      orphanage: orphanage_a,
      request_code: "REQ-STRONG-UPDATE",
      donor_name: "Donatur Awal",
      proposed_amount: 100000,
      status: "pending"
    )

    post login_path, params: {
      email: admin.email,
      password: "AdminTemp-2026!"
    }, as: :json

    assert_response :success

    patch donation_request_path(donation_request.id), params: {
      donation_request: {
        donor_name: "Donatur Diperbarui",
        status: "confirmed",
        orphanage_id: orphanage_b.id
      }
    }, as: :json

    assert_response :success

    donation_request.reload

    assert_equal "Donatur Diperbarui", donation_request.donor_name
    assert_equal "pending", donation_request.status
    assert_equal orphanage_a.id, donation_request.orphanage_id
  end


  test "staff cannot create donation request for another orphanage" do
    another_orphanage = orphanages(:two)

    post donation_requests_path, params: {
      donation_request: {
        orphanage_id: another_orphanage.id,
        request_code: "REQ-STAFF-FORGED",
        donor_name: "Donatur Test",
        proposed_amount: 150000
      }
    }, as: :json

    assert_response :created

    donation_request = DonationRequest.find_by!(
      request_code: "REQ-STAFF-FORGED"
    )

    assert_equal @orphanage.id, donation_request.orphanage_id
    assert_not_equal another_orphanage.id,
                     donation_request.orphanage_id
  end

end