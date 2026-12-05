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

ActiveRecord::Schema[8.2].define(version: 2026_12_05_090744) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "donation_request_events", force: :cascade do |t|
    t.bigint "donation_request_id", null: false
    t.string "event_type", null: false
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["donation_request_id"], name: "index_donation_request_events_on_donation_request_id"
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
    t.index ["orphanage_id", "status"], name: "index_donation_requests_on_orphanage_and_status"
    t.index ["request_code"], name: "index_donation_requests_on_request_code", unique: true
    t.check_constraint "proposed_amount > 0::numeric", name: "check_donation_requests_proposed_amount_positive"
  end

  create_table "orphanages", force: :cascade do |t|
    t.string "name", null: false
    t.text "address", null: false
    t.string "phone"
    t.string "email"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "users", force: :cascade do |t|
    t.bigint "orphanage_id", null: false
    t.string "name", null: false
    t.string "email", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "role", default: "staff", null: false
    t.integer "auth_version", default: 0, null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["orphanage_id"], name: "index_users_on_orphanage_id"
  end

  add_foreign_key "donation_request_events", "donation_requests"
  add_foreign_key "donation_requests", "orphanages"
  add_foreign_key "users", "orphanages"
end
