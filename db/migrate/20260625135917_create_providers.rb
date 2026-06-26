class CreateProviders < ActiveRecord::Migration[8.1]
  def change
    create_table :providers do |t|
      t.string :email, null: false
      t.string :stripe_account_id

      t.timestamps
    end

    add_index :providers, :email, unique: true
    add_index :providers, :stripe_account_id, unique: true
  end
end