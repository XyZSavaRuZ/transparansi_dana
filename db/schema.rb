# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_28_114013) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "audit_events", force: :cascade do |t|
    t.string "auditable_type", null: false
    t.bigint "auditable_id", null: false
    t.string "action", null: false
    t.bigint "actor_id", null: false
    t.string "actor_name", null: false
    t.string "actor_email", null: false
    t.text "reason", null: false
    t.jsonb "metadata", default: {}, null: false
    t.string "event_hash"
    t.string "fabric_tx_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["actor_id"], name: "index_audit_events_on_actor_id"
    t.index ["auditable_type", "auditable_id", "created_at"], name: "index_audit_events_on_auditable_and_created_at"
    t.index ["fabric_tx_id"], name: "index_audit_events_on_fabric_tx_id"
    t.check_constraint "action::text = ANY (ARRAY['archived'::character varying, 'restored'::character varying]::text[])", name: "check_audit_events_action"
  end

  create_table "donation_request_events", force: :cascade do |t|
    t.bigint "donation_request_id", null: false
    t.string "event_type", null: false
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["donation_request_id"], name: "index_donation_request_events_on_donation_request_id"
    t.check_constraint "event_type::text = ANY (ARRAY['created'::character varying, 'confirmed'::character varying, 'rejected'::character varying]::text[])", name: "check_donation_request_events_event_type"
  end

  create_table "donation_requests", force: :cascade do |t|
    t.bigint "orphanage_id", null: false
    t.string "request_code", null: false
    t.string "donor_name", null: false
    t.string "donor_email"
    t.decimal "proposed_amount", precision: 15, scale: 2, null: false
    t.string "status", default: "pending", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.date "donation_date"
    t.string "payment_method"
    t.text "description"
    t.datetime "deleted_at"
    t.text "deletion_reason"
    t.bigint "deleted_by_id"
    t.index ["deleted_at"], name: "index_donation_requests_on_deleted_at"
    t.index ["deleted_by_id"], name: "index_donation_requests_on_deleted_by_id"
    t.index ["orphanage_id", "status"], name: "index_donation_requests_on_orphanage_and_status"
    t.index ["request_code"], name: "index_donation_requests_on_request_code", unique: true
    t.check_constraint "deleted_at IS NULL AND deleted_by_id IS NULL AND deletion_reason IS NULL OR deleted_at IS NOT NULL AND deleted_by_id IS NOT NULL AND deletion_reason IS NOT NULL AND length(TRIM(BOTH FROM deletion_reason)) > 0", name: "check_donation_requests_soft_delete_consistency"
    t.check_constraint "payment_method IS NULL OR (payment_method::text = ANY (ARRAY['transfer'::character varying, 'cash'::character varying, 'e_wallet'::character varying, 'other'::character varying]::text[]))", name: "check_donation_requests_payment_method"
    t.check_constraint "proposed_amount > 0::numeric", name: "check_donation_requests_proposed_amount_positive"
    t.check_constraint "status::text = ANY (ARRAY['pending'::character varying, 'confirmed'::character varying, 'rejected'::character varying]::text[])", name: "check_donation_requests_status"
  end

  create_table "donations", force: :cascade do |t|
    t.bigint "orphanage_id", null: false
    t.string "donation_code", null: false
    t.string "donor_name", null: false
    t.string "donor_email"
    t.decimal "amount", precision: 15, scale: 2, null: false
    t.date "donation_date", null: false
    t.string "payment_method", null: false
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "donation_request_id"
    t.datetime "deleted_at"
    t.text "deletion_reason"
    t.bigint "deleted_by_id"
    t.index ["deleted_at"], name: "index_donations_on_deleted_at"
    t.index ["deleted_by_id"], name: "index_donations_on_deleted_by_id"
    t.index ["donation_code"], name: "index_donations_on_donation_code", unique: true
    t.index ["donation_request_id"], name: "index_donations_on_donation_request_id", unique: true
    t.index ["orphanage_id", "donation_date"], name: "index_donations_on_orphanage_and_date"
    t.index ["orphanage_id"], name: "index_donations_on_orphanage_id"
    t.check_constraint "amount > 0::numeric", name: "donations_amount_positive"
    t.check_constraint "deleted_at IS NULL AND deleted_by_id IS NULL AND deletion_reason IS NULL OR deleted_at IS NOT NULL AND deleted_by_id IS NOT NULL AND deletion_reason IS NOT NULL AND length(TRIM(BOTH FROM deletion_reason)) > 0", name: "check_donations_soft_delete_consistency"
    t.check_constraint "payment_method::text = ANY (ARRAY['transfer'::character varying, 'cash'::character varying, 'e_wallet'::character varying, 'other'::character varying]::text[])", name: "check_donations_payment_method"
  end

  create_table "orphanages", force: :cascade do |t|
    t.string "name", null: false
    t.text "address", null: false
    t.string "phone"
    t.string "email"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "deleted_at"
    t.text "deletion_reason"
    t.bigint "deleted_by_id"
    t.index ["deleted_at"], name: "index_orphanages_on_deleted_at"
    t.index ["deleted_by_id"], name: "index_orphanages_on_deleted_by_id"
    t.check_constraint "deleted_at IS NULL AND deleted_by_id IS NULL AND deletion_reason IS NULL OR deleted_at IS NOT NULL AND deleted_by_id IS NOT NULL AND deletion_reason IS NOT NULL AND length(TRIM(BOTH FROM deletion_reason)) > 0", name: "check_orphanages_soft_delete_consistency"
  end

  create_table "users", force: :cascade do |t|
    t.bigint "orphanage_id"
    t.string "name", null: false
    t.string "email", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "role", default: "admin", null: false
    t.integer "auth_version", default: 0, null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["orphanage_id"], name: "index_users_on_orphanage_id"
  end

  add_foreign_key "audit_events", "users", column: "actor_id", on_delete: :restrict
  add_foreign_key "donation_request_events", "donation_requests"
  add_foreign_key "donation_requests", "orphanages"
  add_foreign_key "donation_requests", "users", column: "deleted_by_id", on_delete: :restrict
  add_foreign_key "donations", "donation_requests"
  add_foreign_key "donations", "orphanages"
  add_foreign_key "donations", "users", column: "deleted_by_id", on_delete: :restrict
  add_foreign_key "orphanages", "users", column: "deleted_by_id", on_delete: :restrict
  add_foreign_key "users", "orphanages"
end
