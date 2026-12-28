class AddIntegrityCheckConstraintsToDonationTables < ActiveRecord::Migration[8.1]
  def change
    add_check_constraint :donation_requests,
      "status IN ('pending', 'confirmed', 'rejected')",
      name: "check_donation_requests_status"

    add_check_constraint :donation_requests,
      "payment_method IS NULL OR payment_method IN ('transfer', 'cash', 'e_wallet', 'other')",
      name: "check_donation_requests_payment_method"

    add_check_constraint :donations,
      "payment_method IN ('transfer', 'cash', 'e_wallet', 'other')",
      name: "check_donations_payment_method"

    add_check_constraint :donation_request_events,
      "event_type IN ('created', 'confirmed', 'rejected')",
      name: "check_donation_request_events_event_type"
  end
end
