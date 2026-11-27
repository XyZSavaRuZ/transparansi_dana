class CreateDonationRequests < ActiveRecord::Migration[8.1]
  def change
    create_table :donation_requests do |t|
      t.references :orphanage,
                   null: false,
                   foreign_key: true,
                   index: false

      t.string :request_code, null: false
      t.string :donor_name, null: false
      t.string :donor_email
      t.decimal :proposed_amount, precision: 15, scale: 2, null: false
      t.string :status, null: false, default: "pending"

      t.timestamps
    end

    add_index :donation_requests, :request_code, unique: true

    add_index :donation_requests,
              [:orphanage_id, :status],
              name: "index_donation_requests_on_orphanage_and_status"
  end
end