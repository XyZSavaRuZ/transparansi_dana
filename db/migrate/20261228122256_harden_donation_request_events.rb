
class HardenDonationRequestEvents < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      CREATE OR REPLACE FUNCTION prevent_donation_request_event_mutation()
      RETURNS trigger
      LANGUAGE plpgsql
      AS $$
      BEGIN
        RAISE EXCEPTION
          'Donation request events are immutable: UPDATE and DELETE are prohibited.';
      END;
      $$;
    SQL

    execute <<~SQL
      CREATE TRIGGER donation_request_events_immutable
      BEFORE UPDATE OR DELETE ON donation_request_events
      FOR EACH ROW
      EXECUTE FUNCTION prevent_donation_request_event_mutation();
    SQL
  end

  def down
    execute <<~SQL
      DROP TRIGGER IF EXISTS donation_request_events_immutable
      ON donation_request_events;
    SQL

    execute <<~SQL
      DROP FUNCTION IF EXISTS prevent_donation_request_event_mutation();
    SQL
  end
end