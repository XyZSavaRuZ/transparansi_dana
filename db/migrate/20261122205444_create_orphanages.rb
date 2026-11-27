class CreateOrphanages < ActiveRecord::Migration[8.1]
  def change
    create_table :orphanages do |t|
      t.string :name, null: false
      t.text :address, null: false
      t.string :phone
      t.string :email
      t.text :description

      t.timestamps
    end
  end
end
