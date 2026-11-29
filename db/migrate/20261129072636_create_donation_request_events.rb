class CreateDonationRequestEvents < ActiveRecord::Migration[8.2]
  def change
    create_table :donation_request_events do |t|
      t.references :donation_request,
                   null: false,
                   foreign_key: true

      t.string :event_type, null: false
      t.text :description

      t.timestamps
    end
  end
end
