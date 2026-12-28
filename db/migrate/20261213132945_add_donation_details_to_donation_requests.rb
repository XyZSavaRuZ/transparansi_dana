class AddDonationDetailsToDonationRequests < ActiveRecord::Migration[8.1]
  def change
    add_column :donation_requests, :donation_date, :date
    add_column :donation_requests, :payment_method, :string
    add_column :donation_requests, :description, :text
  end
end
