class HardenAuditEvents < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      CREATE OR REPLACE FUNCTION prevent_audit_event_mutation()
      RETURNS trigger
      LANGUAGE plpgsql
      AS $$
      BEGIN
        RAISE EXCEPTION
          'Audit events are immutable: UPDATE and DELETE are prohibited.';
      END;
      $$;
    SQL

    execute <<~SQL
      CREATE TRIGGER audit_events_immutable
      BEFORE UPDATE OR DELETE ON audit_events
      FOR EACH ROW
      EXECUTE FUNCTION prevent_audit_event_mutation();
    SQL
  end

  def down
    execute <<~SQL
      DROP TRIGGER IF EXISTS audit_events_immutable ON audit_events;
    SQL

    execute <<~SQL
      DROP FUNCTION IF EXISTS prevent_audit_event_mutation();
    SQL
  end
end
