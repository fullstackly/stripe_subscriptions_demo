namespace :stripe do
  desc "Reconcile Stripe customers/subscriptions into local users. Optionally provide USER_ID to target a single user."
  task :reconcile_users => :environment do
    require "stripe"

    Stripe.api_key ||= ENV.fetch("STRIPE_SECRET_KEY")

    scope = if ENV["USER_ID"].present?
      User.where(id: ENV["USER_ID"]) 
    else
      User.all
    end

    scope.find_each do |user|
      next if user.stripe_subscription_id.present? && user.stripe_subscription_status.present?

      # Try by stored customer id first
      if user.stripe_customer_id.present?
        customer_id = user.stripe_customer_id
      else
        # try find customer by email
        customers = Stripe::Customer.list(email: user.email, limit: 3)
        customer_id = customers.data.first&.id
        if customer_id
          user.update!(stripe_customer_id: customer_id)
        end
      end

      if customer_id.blank?
        puts "User #{user.id} (#{user.email}) — no Stripe customer found"
        next
      end

      subs = Stripe::Subscription.list(customer: customer_id, limit: 10)
      if subs.data.empty?
        puts "User #{user.id} (#{user.email}) — customer #{customer_id} has no subscriptions"
        next
      end

      # Prefer active/trialing subscription
      chosen = subs.data.find { |s| s.status == "active" } || subs.data.find { |s| s.status == "trialing" } || subs.data.first

      user.update!(stripe_subscription_id: chosen.id, stripe_subscription_status: chosen.status)
      puts "Updated user #{user.id} (#{user.email}) -> subscription #{chosen.id} status=#{chosen.status}"
    rescue Stripe::StripeError => e
      puts "Stripe error for user #{user.id}: #{e.message}"
    end
  end
end
