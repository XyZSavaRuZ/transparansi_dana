require "test_helper"

class OrphanagesControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    get orphanages_index_url
    assert_response :success
  end
end
