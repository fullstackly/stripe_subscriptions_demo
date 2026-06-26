class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  scope :active_subscribers, -> {
    where.not(stripe_subscription_id: nil)
      .where(stripe_subscription_status: %w[active trialing])
  }

  scope :not_yet_migrated, -> {
    where.not(stripe_customer_id: SubscriptionMigrationPlan.select(:platform_customer_id).distinct)
  }

  has_many :customers, dependent: :destroy
end
