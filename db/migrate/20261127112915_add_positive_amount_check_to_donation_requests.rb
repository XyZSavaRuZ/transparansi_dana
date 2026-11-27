class AddPositiveAmountCheckToDonationRequests < ActiveRecord::Migration[8.1]
  def change
    add_check_constraint :donation_requests,
                         "proposed_amount > 0",
                         name: "check_donation_requests_proposed_amount_positive"
  end
end
