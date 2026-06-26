class AddProviderStripeAccountData < ActiveRecord::Migration[8.1]
  def change
    add_column :providers, :charges_enabled, :boolean, default: false
    add_column :providers, :payouts_enabled, :boolean, default: false
    add_column :providers, :details_submitted, :boolean, default: false
  end
end
