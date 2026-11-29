require "test_helper"

class DonationRequestsConcurrencyTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  setup do
    @orphanage = Orphanage.create!(
      name: "Panti Uji Konkurensi",
      address: "Alamat Pengujian"
    )

    @request_code = "REQ-CONCURRENT-001"
  end

  teardown do
    DonationRequest.where(
      request_code: @request_code
    ).destroy_all

    @orphanage&.destroy!
  end

  test "only one request succeeds when two requests use the same code concurrently" do
    ready = Queue.new
    start = Queue.new

    params = {
      orphanage_id: @orphanage.id,
      request_code: @request_code,
      donor_name: "Donatur Uji",
      proposed_amount: 100000
    }

    threads = 2.times.map do
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          ready << true
          start.pop

          DonationRequestCreator.call(params)
        end
      end
    end

    2.times { ready.pop }
    2.times { start << true }

    results = threads.map(&:value)

    assert_equal 1, results.count(&:success?)
    assert_equal 1, results.count { |result| result.error == :conflict }

    assert_equal 1,
                 DonationRequest.where(
                   request_code: @request_code
                 ).count
  end
end
