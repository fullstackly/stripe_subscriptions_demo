class AddStripeSubscriptionStatusToUsers < ActiveRecord::Migration[7.0]
  def change
    add_column :users, :stripe_subscription_status, :string
    add_index :users, :stripe_subscription_status
  end
end
