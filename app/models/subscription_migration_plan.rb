class SubscriptionMigrationPlan < ApplicationRecord
  enum :status, { scheduled: 0, pending: 1, completed: 2, failed: 3 }

  validates :platform_customer_id, presence: true
  validates :platform_subscription_id, presence: true
  validates :migrate_at, presence: true

  belongs_to :customer, class_name: "Customer", foreign_key: "connect_customer_id"
end
