require "test_helper"

class OrphanagesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @orphanage = orphanages(:one)

    @admin = User.create!(
      name: "Admin Test",
      email: "admin-orphanage@example.com",
      password: "AdminTemp-2026!",
      role: "admin",
      orphanage: @orphanage
    )

    @staff = User.create!(
      name: "Staff Test",
      email: "staff-orphanage@example.com",
      password: "StaffTemp-2026!",
      role: "staff",
      orphanage: @orphanage
    )
  end

  test "unauthenticated user cannot access orphanages index" do
    get orphanages_path

    assert_response :unauthorized
  end

  test "staff can access orphanages index" do
    login_as_staff

    get orphanages_path

    assert_response :success
  end

  test "staff can access orphanage show" do
    login_as_staff

    get orphanage_path(@orphanage)

    assert_response :success
  end

  test "staff cannot access new orphanage form" do
    login_as_staff

    get new_orphanage_path

    assert_response :forbidden
  end

  test "admin can access new orphanage form" do
    login_as_admin

    get new_orphanage_path

    assert_response :success
  end


  test "staff cannot create an orphanage" do
    login_as_staff

    assert_no_difference "Orphanage.count" do
      post orphanages_path, params: {
        orphanage: {
          name: "Panti Asuhan Tidak Sah",
          address: "Medan",
          phone: "081234567890",
          email: "tidak-sah@example.com",
          description: "Percobaan oleh staff"
        }
      }
    end

    assert_response :forbidden
  end

  test "staff cannot destroy an orphanage" do
    login_as_staff

    assert_no_difference "Orphanage.count" do
      delete orphanage_path(@orphanage)
    end

    assert_response :forbidden
    assert Orphanage.exists?(@orphanage.id)
  end


  private

  def login_as_staff
    post login_path, params: {
      email: @staff.email,
      password: "StaffTemp-2026!"
    }, as: :json

    assert_response :success
  end

  def login_as_admin
    post login_path, params: {
      email: @admin.email,
      password: "AdminTemp-2026!"
    }, as: :json

    assert_response :success
  end
end
