class AddDonationRequestToDonations < ActiveRecord::Migration[8.1]
  def change
    add_reference :donations,
                  :donation_request,
                  null: true,
                  foreign_key: true,
                  index: { unique: true }
  end
end
