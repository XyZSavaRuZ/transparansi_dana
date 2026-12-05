class AddAuthVersionToUsers < ActiveRecord::Migration[8.2]
  def change
    add_column :users, :auth_version, :integer, default: 0, null: false
  end
end
