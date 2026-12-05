
require "test_helper"

class DonationRequestsNPlusOneTest < ActionDispatch::IntegrationTest
  test "measures orphanage queries after optimization" do
    orphanages_for_test = [
      orphanages(:one),
      orphanages(:two),
      Orphanage.create!(
        name: "Panti Asuhan N Plus Three",
        address: "Jalan Pengujian Nomor 3"
      )
    ]

    admin = User.create!(
      name: "Admin N Plus One Test",
      email: "admin-n-plus-one@example.com",
      password: "AdminTemp-2026!",
      role: "admin",
      orphanage: orphanages_for_test.first
    )

    3.times do |i|
      DonationRequest.create!(
        orphanage: orphanages_for_test[i],
        request_code: "REQ-NPLUS-#{i}",
        donor_name: "NPLUS Donatur #{i}",
        proposed_amount: 100000,
        status: "pending"
      )
    end

    post login_path, params: {
      email: admin.email,
      password: "AdminTemp-2026!"
    }, as: :json

    assert_response :success

    select_queries = []

    subscriber = lambda do |_name, _start, _finish, _id, payload|
      sql = payload[:sql].to_s

      next unless sql.match?(/\A\s*SELECT\b/i)
      next if payload[:name] == "SCHEMA"

      select_queries << {
        sql: sql,
        cached: payload[:cached]
      }
    end

    ActiveSupport::Notifications.subscribed(
      subscriber,
      "sql.active_record"
    ) do
      ActiveRecord::Base.uncached do
        get donation_requests_path, params: {
          donor_name: "NPLUS",
          per_page: 10
        }, as: :json
      end
    end

    assert_response :success

    body = response.parsed_body
    assert_equal 3, body["data"].length

    orphanage_queries = select_queries.count do |query|
      query[:sql].match?(/\bFROM\s+"?orphanages"?\b/i)
    end

    orphanage_database_queries = select_queries.count do |query|
      query[:sql].match?(/\bFROM\s+"?orphanages"?\b/i) &&
        !query[:cached]
    end

    puts "\n===== N+1 AFTER OPTIMIZATION ====="
    puts "Total SELECT events: #{select_queries.length}"
    puts "Orphanage SELECT events: #{orphanage_queries}"
    puts "Orphanage database queries: #{orphanage_database_queries}"

    select_queries.each do |query|
      label = query[:cached] ? "CACHE" : "DATABASE"
      puts "[#{label}] #{query[:sql]}"
    end

    puts "================================="

    assert_equal 1, orphanage_queries
    assert_equal 1, orphanage_database_queries
  end

  test "measures orphanage queries before optimization" do
    orphanages_for_test = [
      orphanages(:one),
      orphanages(:two),
      Orphanage.create!(
        name: "Panti Asuhan N Plus Baseline",
        address: "Jalan Baseline Nomor 3"
      )
    ]

    3.times do |i|
      DonationRequest.create!(
        orphanage: orphanages_for_test[i],
        request_code: "REQ-BASELINE-#{i}",
        donor_name: "BASELINE Donatur #{i}",
        proposed_amount: 100000,
        status: "pending"
      )
    end

    select_queries = []

    subscriber = lambda do |_name, _start, _finish, _id, payload|
      sql = payload[:sql].to_s

      next unless sql.match?(/\A\s*SELECT\b/i)
      next if payload[:name] == "SCHEMA"

      select_queries << sql unless payload[:cached]
    end

    ActiveSupport::Notifications.subscribed(
      subscriber,
      "sql.active_record"
    ) do
      ActiveRecord::Base.uncached do
        records = DonationRequest
          .where("donor_name ILIKE ?", "%BASELINE%")
          .order(created_at: :desc, id: :desc)
          .limit(10)
          .to_a

        records.each do |record|
          record.orphanage.name
        end
      end
    end

    orphanage_queries = select_queries.count do |sql|
      sql.match?(/\bFROM\s+"?orphanages"?\b/i)
    end

    puts "\n===== N+1 BEFORE OPTIMIZATION ====="
    puts "Orphanage database queries: #{orphanage_queries}"
    puts "================================="

    assert_equal 3, orphanage_queries
  end

  test "measures SELECT queries for show endpoint" do
    orphanage = orphanages(:one)

    admin = User.create!(
      name: "Admin Show Query Test",
      email: "admin-show-query@example.com",
      password: "AdminTemp-2026!",
      role: "admin",
      orphanage: orphanage
    )

    donation_request = DonationRequest.create!(
      orphanage: orphanage,
      request_code: "REQ-SHOW-QUERY",
      donor_name: "Donatur Show",
      proposed_amount: 150000,
      status: "pending"
    )

    post login_path, params: {
      email: admin.email,
      password: "AdminTemp-2026!"
    }, as: :json

    assert_response :success

    select_queries = []

    subscriber = lambda do |_name, _start, _finish, _id, payload|
      sql = payload[:sql].to_s

      next unless sql.match?(/\A\s*SELECT\b/i)
      next if payload[:name] == "SCHEMA"

      select_queries << {
        sql: sql,
        cached: payload[:cached]
      }
    end

    ActiveSupport::Notifications.subscribed(
      subscriber,
      "sql.active_record"
    ) do
      ActiveRecord::Base.uncached do
        get donation_request_path(donation_request.id), as: :json
      end
    end

    assert_response :success

    body = response.parsed_body

    assert_equal "REQ-SHOW-QUERY",
                 body.dig("data", "request_code")

    donation_request_queries = select_queries.count do |query|
      query[:sql].match?(/\bFROM\s+"?donation_requests"?\b/i)
    end

    orphanage_queries = select_queries.count do |query|
      query[:sql].match?(/\bFROM\s+"?orphanages"?\b/i)
    end

    puts "\n===== SHOW QUERY MEASUREMENT ====="
    puts "Total SELECT events: #{select_queries.length}"
    puts "DonationRequest SELECT events: #{donation_request_queries}"
    puts "Orphanage SELECT events: #{orphanage_queries}"
    puts "================================="

    assert_equal 1, donation_request_queries
    assert_equal 0, orphanage_queries
  end
end