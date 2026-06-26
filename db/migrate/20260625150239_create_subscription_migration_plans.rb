class CreateSubscriptionMigrationPlans < ActiveRecord::Migration[8.1]
  def change
    create_table :subscription_migration_plans do |t|
      t.string :platform_customer_id, null: false
      t.string :platform_subscription_id, null: false

      t.string :connect_customer_id
      t.string :connect_subscription_id

      t.datetime :migrate_at, null: false

      t.integer :status, default: 0, null: false

      t.timestamps
    end
  end
end
