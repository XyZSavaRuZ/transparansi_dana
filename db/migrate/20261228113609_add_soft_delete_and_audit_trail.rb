class AddSoftDeleteAndAuditTrail < ActiveRecord::Migration[8.1]
  def change
    # Soft delete untuk tiga tabel utama.
    %i[orphanages donation_requests donations].each do |table|
      add_column table, :deleted_at, :datetime
      add_column table, :deletion_reason, :text

      add_reference table, :deleted_by,
        foreign_key: { to_table: :users, on_delete: :restrict }

      add_index table, :deleted_at

      add_check_constraint table,
        "(deleted_at IS NULL AND deleted_by_id IS NULL AND deletion_reason IS NULL) OR " \
        "(deleted_at IS NOT NULL AND deleted_by_id IS NOT NULL AND deletion_reason IS NOT NULL AND length(trim(deletion_reason)) > 0)",
        name: "check_#{table}_soft_delete_consistency"
    end

    # Audit trail terpusat.
    create_table :audit_events do |t|
      t.string :auditable_type, null: false
      t.bigint :auditable_id, null: false

      t.string :action, null: false

      t.references :actor,
        null: false,
        foreign_key: { to_table: :users, on_delete: :restrict }

      # Snapshot identitas aktor saat tindakan dilakukan.
      t.string :actor_name, null: false
      t.string :actor_email, null: false

      t.text :reason, null: false
      t.jsonb :metadata, null: false, default: {}

      # Integrasi Hyperledger Fabric.
      t.string :event_hash
      t.string :fabric_tx_id

      t.timestamps
    end

    add_index :audit_events,
      [:auditable_type, :auditable_id, :created_at],
      name: "index_audit_events_on_auditable_and_created_at"

    add_index :audit_events, :fabric_tx_id

    add_check_constraint :audit_events,
      "action IN ('archived', 'restored')",
      name: "check_audit_events_action"
  end
end
