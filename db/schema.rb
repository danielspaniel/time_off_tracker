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

ActiveRecord::Schema[8.1].define(version: 2026_02_28_202631) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "companies", force: :cascade do |t|
    t.string "api_key", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.datetime "updated_at", null: false
    t.index ["api_key"], name: "index_companies_on_api_key", unique: true
  end

  create_table "company_dates", force: :cascade do |t|
    t.bigint "company_id", null: false
    t.datetime "created_at", null: false
    t.date "date", null: false
    t.integer "date_type", null: false
    t.string "name", null: false
    t.datetime "updated_at", null: false
    t.index ["company_id", "date", "date_type"], name: "index_company_dates_on_company_id_and_date_and_date_type", unique: true
    t.index ["company_id"], name: "index_company_dates_on_company_id"
  end

  create_table "leave_balances", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "leave_type", null: false
    t.decimal "total_days", precision: 5, scale: 1, default: "0.0", null: false
    t.datetime "updated_at", null: false
    t.decimal "used_days", precision: 5, scale: 1, default: "0.0", null: false
    t.bigint "user_id", null: false
    t.integer "year", null: false
    t.index ["user_id", "leave_type", "year"], name: "index_leave_balances_on_user_id_and_leave_type_and_year", unique: true
    t.index ["user_id"], name: "index_leave_balances_on_user_id"
  end

  create_table "request_responses", force: :cascade do |t|
    t.text "comment"
    t.datetime "created_at", null: false
    t.integer "status", null: false
    t.integer "time_off_request_id", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["time_off_request_id"], name: "index_request_responses_on_time_off_request_id"
    t.index ["user_id"], name: "index_request_responses_on_user_id"
  end

  create_table "time_off_requests", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "discarded_at"
    t.date "end_date", null: false
    t.integer "leave_type", null: false
    t.text "reason"
    t.date "start_date", null: false
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["discarded_at"], name: "index_time_off_requests_on_discarded_at"
    t.index ["user_id"], name: "index_time_off_requests_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.integer "company_id", null: false
    t.datetime "created_at", null: false
    t.string "department"
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "first_name"
    t.string "last_name"
    t.integer "manager_id"
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.integer "role", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["company_id"], name: "index_users_on_company_id"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["manager_id"], name: "index_users_on_manager_id"
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  create_table "versions", force: :cascade do |t|
    t.datetime "created_at"
    t.string "event", null: false
    t.bigint "item_id", null: false
    t.string "item_type", null: false
    t.text "object"
    t.text "object_changes"
    t.string "whodunnit"
    t.index ["item_type", "item_id"], name: "index_versions_on_item_type_and_item_id"
  end

  add_foreign_key "company_dates", "companies"
  add_foreign_key "leave_balances", "users"
  add_foreign_key "request_responses", "time_off_requests"
  add_foreign_key "request_responses", "users"
  add_foreign_key "time_off_requests", "users"
  add_foreign_key "users", "companies"
  add_foreign_key "users", "users", column: "manager_id"
end
