require "test_helper"

class OrphanagesControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    get orphanages_path
    assert_response :success
  end
end