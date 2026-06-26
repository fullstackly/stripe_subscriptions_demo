class PrepareMigrationService
  def self.call(user_id:, provider_id:)
    new(user_id, provider_id).call
  end

  def initialize(user_id, provider_id)
    @user = User.find(user_id)
    @provider = Provider.find(provider_id)
  end

  def call
    customer = find_or_create_customer
    subscription = fetch_platform_subscription

    puts("Subscription not found for User ##{user.id} / #{user.email}") && return if subscription.nil?

    migrate_at = Time.at(current_period_end(subscription))

    plan = SubscriptionMigrationPlan.find_or_initialize_by(
      connect_customer_id: customer.id,
      platform_subscription_id: subscription.id
    )

    plan.assign_attributes(
      platform_customer_id: subscription.customer,
      migrate_at: migrate_at,
      status: :scheduled
    )

    plan.save!
  end

  private

  attr_reader :user, :provider

  def find_or_create_customer
    Customer.find_or_create_by!(user_id: user.id, provider_id: provider.id)
  end

  def fetch_platform_subscription
    Stripe::Subscription.retrieve(user.stripe_subscription_id)
  rescue Stripe::InvalidRequestError => e
    Rails.logger.error("Stripe error for user #{user.id}: #{e.message}")
    nil
  end

  def current_period_end(subscription)
    subscription.try(:[], "items")
                .try(:[], "data")
                &.first
                &.[]("current_period_end")
  end
end