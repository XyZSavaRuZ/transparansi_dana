require "test_helper"

class DonationRequestsIndexTest < ActionDispatch::IntegrationTest
  setup do
    @orphanage = orphanages(:one)

    @admin = User.create!(
      name: "Admin Index Test",
      email: "admin-index@example.com",
      password: "AdminTemp-2026!",
      role: "admin",
      orphanage: @orphanage
    )

    post login_path, params: {
      email: @admin.email,
      password: "AdminTemp-2026!"
    }, as: :json

    assert_response :success
  end

  test "admin can see donation requests with pagination metadata" do
    3.times do |i|
      DonationRequest.create!(
        orphanage: @orphanage,
        request_code: "REQ-INDEX-#{i}",
        donor_name: "Donatur #{i}",
        proposed_amount: 100000 + (i * 10000),
        status: "pending"
      )
    end

    get donation_requests_path, params: {
      page: 1,
      per_page: 2
    }, as: :json

    assert_response :success

    body = response.parsed_body

    assert_equal "success", body["status"]
    assert_equal 2, body["data"].length
    assert_equal 1, body.dig("pagination", "page")
    assert_equal 2, body.dig("pagination", "per_page")
    assert_equal 2, body.dig("pagination", "total_pages")
    assert_equal 3, body.dig("pagination", "total_items")
  end

  
  test "filters donation requests by status" do
    DonationRequest.create!(
      orphanage: @orphanage,
      request_code: "REQ-FILTER-PENDING",
      donor_name: "Donatur Pending",
      proposed_amount: 100000,
      status: "pending"
    )

    DonationRequest.create!(
      orphanage: @orphanage,
      request_code: "REQ-FILTER-CONFIRMED",
      donor_name: "Donatur Confirmed",
      proposed_amount: 200000,
      status: "confirmed"
    )

    get donation_requests_path, params: {
      status: "confirmed"
    }, as: :json

    assert_response :success

    body = response.parsed_body

    assert_equal 1, body["data"].length
    assert_equal "REQ-FILTER-CONFIRMED",
                 body.dig("data", 0, "request_code")
    assert_equal "confirmed", body.dig("data", 0, "status")
    assert_equal 1, body.dig("pagination", "total_items")
  end


  test "filters donation requests by donor name" do
    DonationRequest.create!(
      orphanage: @orphanage,
      request_code: "REQ-DONOR-BUDI",
      donor_name: "Budi Santoso",
      proposed_amount: 100000,
      status: "pending"
    )

    DonationRequest.create!(
      orphanage: @orphanage,
      request_code: "REQ-DONOR-ANDI",
      donor_name: "Andi Saputra",
      proposed_amount: 200000,
      status: "pending"
    )

    get donation_requests_path, params: {
      donor_name: "budi"
    }, as: :json

    assert_response :success

    body = response.parsed_body

    assert_equal 1, body["data"].length
    assert_equal "REQ-DONOR-BUDI",
                 body.dig("data", 0, "request_code")
    assert_equal "Budi Santoso",
                 body.dig("data", 0, "donor_name")
    assert_equal 1, body.dig("pagination", "total_items")
  end

  
  test "sorts donation requests by proposed amount ascending" do
    DonationRequest.create!(
      orphanage: @orphanage,
      request_code: "REQ-SORT-LOW",
      donor_name: "Donatur A",
      proposed_amount: 50000,
      status: "pending"
    )

    DonationRequest.create!(
      orphanage: @orphanage,
      request_code: "REQ-SORT-HIGH",
      donor_name: "Donatur B",
      proposed_amount: 200000,
      status: "pending"
    )

    get donation_requests_path, params: {
      sort: "proposed_amount",
      direction: "asc"
    }, as: :json

    assert_response :success

    body = response.parsed_body

    amounts = body["data"].map { |record| record["proposed_amount"] }

    assert_equal ["50000.0", "200000.0"], amounts
  end


 test "rejects unsupported sorting direction" do
  get donation_requests_path, params: {
    sort: "created_at",
    direction: "sideways"
  }, as: :json

  assert_response :bad_request

  body = response.parsed_body

  assert_equal "error", body["status"]
  assert_equal "invalid_query", body.dig("error", "code")
end


  test "rejects per_page greater than maximum limit" do
    get donation_requests_path, params: {
      per_page: 101
    }, as: :json

    assert_response :bad_request

    body = response.parsed_body

    assert_equal "invalid_query", body.dig("error", "code")
  end


  test "rejects per_page equal to zero" do
    get donation_requests_path, params: {
      per_page: 0
    }, as: :json

    assert_response :bad_request

    body = response.parsed_body

    assert_equal "invalid_query", body.dig("error", "code")
  end

    test "rejects negative per_page" do
    get donation_requests_path, params: {
      per_page: -1
    }, as: :json

    assert_response :bad_request

    body = response.parsed_body

    assert_equal "invalid_query", body.dig("error", "code")
  end

    test "rejects page equal to zero" do
    get donation_requests_path, params: {
      page: 0
    }, as: :json

    assert_response :bad_request

    body = response.parsed_body

    assert_equal "invalid_query", body.dig("error", "code")
  end

    test "rejects unauthenticated access to index" do
    delete logout_path, as: :json

    get donation_requests_path, as: :json

    assert_response :unauthorized

    body = response.parsed_body

    assert_equal "error", body["status"]
    assert_equal "unauthorized", body.dig("error", "code")
  end

    test "staff can only see donation requests from own orphanage" do
    orphanage_b = orphanages(:two)

    staff = User.create!(
      name: "Staff Index Test",
      email: "staff-index@example.com",
      password: "StaffTemp-2026!",
      role: "staff",
      orphanage: @orphanage
    )

    own_request = DonationRequest.create!(
      orphanage: @orphanage,
      request_code: "REQ-STAFF-OWN",
      donor_name: "Donatur Panti A",
      proposed_amount: 100000,
      status: "pending"
    )

    other_request = DonationRequest.create!(
      orphanage: orphanage_b,
      request_code: "REQ-STAFF-OTHER",
      donor_name: "Donatur Panti B",
      proposed_amount: 200000,
      status: "pending"
    )

    post login_path, params: {
      email: staff.email,
      password: "StaffTemp-2026!"
    }, as: :json

    assert_response :success

    get donation_requests_path, as: :json

    assert_response :success

    body = response.parsed_body
    request_codes = body["data"].map { |record| record["request_code"] }

    assert_includes request_codes, own_request.request_code
    assert_not_includes request_codes, other_request.request_code
  end
end
