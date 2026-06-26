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

ActiveRecord::Schema[8.1].define(version: 2026_06_26_070912) do
  create_table "customers", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "provider_id", null: false
    t.string "stripe_customer_id"
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["provider_id"], name: "index_customers_on_provider_id"
    t.index ["user_id"], name: "index_customers_on_user_id"
  end

  create_table "providers", force: :cascade do |t|
    t.boolean "charges_enabled", default: false
    t.datetime "created_at", null: false
    t.boolean "details_submitted", default: false
    t.string "email", null: false
    t.boolean "payouts_enabled", default: false
    t.string "stripe_account_id"
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_providers_on_email", unique: true
    t.index ["stripe_account_id"], name: "index_providers_on_stripe_account_id", unique: true
  end

  create_table "subscription_migration_plans", force: :cascade do |t|
    t.string "connect_customer_id"
    t.string "connect_subscription_id"
    t.datetime "created_at", null: false
    t.datetime "migrate_at", null: false
    t.string "platform_customer_id", null: false
    t.string "platform_subscription_id", null: false
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
  end

  create_table "subscriptions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "current_period_end"
    t.integer "customer_id", null: false
    t.integer "provider_id", null: false
    t.integer "status", default: 0, null: false
    t.string "stripe_subscription_id"
    t.datetime "updated_at", null: false
    t.index ["customer_id"], name: "index_subscriptions_on_customer_id"
    t.index ["provider_id"], name: "index_subscriptions_on_provider_id"
    t.index ["stripe_subscription_id"], name: "index_subscriptions_on_stripe_subscription_id", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.string "stripe_customer_id"
    t.string "stripe_subscription_id"
    t.string "stripe_subscription_status"
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["stripe_customer_id"], name: "index_users_on_stripe_customer_id"
    t.index ["stripe_subscription_status"], name: "index_users_on_stripe_subscription_status"
  end

  add_foreign_key "customers", "providers"
  add_foreign_key "customers", "users"
  add_foreign_key "subscriptions", "customers"
  add_foreign_key "subscriptions", "providers"
end
