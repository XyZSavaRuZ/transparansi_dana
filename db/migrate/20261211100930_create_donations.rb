class CreateDonations < ActiveRecord::Migration[8.1]
  def change
    create_table :donations do |t|
      t.references :orphanage, null: false, foreign_key: true

      t.string :donation_code, null: false
      t.string :donor_name, null: false
      t.string :donor_email
      t.decimal :amount, precision: 15, scale: 2, null: false
      t.date :donation_date, null: false
      t.string :payment_method, null: false
      t.text :description

      t.timestamps
    end

    add_index :donations, :donation_code, unique: true

    add_index :donations,
              [:orphanage_id, :donation_date],
              name: "index_donations_on_orphanage_and_date"

    add_check_constraint :donations,
                         "amount > 0",
                         name: "donations_amount_positive"
  end
end
