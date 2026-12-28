class AddCentralAdminSupportToUsers < ActiveRecord::Migration[8.1]
  def up
    change_column_null :users, :orphanage_id, true

    change_column_default :users, :role, from: "staff", to: "admin"
  end

  def down
    if select_value("SELECT 1 FROM users WHERE orphanage_id IS NULL LIMIT 1")
      raise ActiveRecord::IrreversibleMigration,
            "Tidak dapat mewajibkan orphanage_id selama ada admin pusat."
    end

    change_column_default :users, :role, from: "admin", to: "staff"
    change_column_null :users, :orphanage_id, false
  end
end
