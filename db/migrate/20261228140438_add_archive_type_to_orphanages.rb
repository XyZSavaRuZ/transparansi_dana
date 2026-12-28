
class AddArchiveTypeToOrphanages < ActiveRecord::Migration[8.1]
  def change
    add_column :orphanages, :archive_type, :string

    add_check_constraint :orphanages,
      "(deleted_at IS NULL AND archive_type IS NULL) OR " \
      "(deleted_at IS NOT NULL AND archive_type IN ('temporary', 'permanent'))",
      name: "check_orphanages_archive_type_consistency"
  end
end
