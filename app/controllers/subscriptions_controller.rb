class SubscriptionsController < ApplicationController
  before_action :authenticate_user!

  def show
    # If returning from Checkout, reconcile session to update user record
    if params[:session_id].present?
      # Ensure we always use a single string value even if param is repeated or nested
      session_id = params[:session_id]
      # Unwrap nested arrays (defensive) and coerce to string
      session_id = session_id.first while session_id.is_a?(Array)
      session_id = session_id.to_s
      if session_id.present?
        begin
          Rails.logger.info("SubscriptionsController#show - session_id class=#{session_id.class} value=#{session_id.inspect}")
          # Pass expand as a parameter map (first arg) so the gem treats it as
          # request parameters, not request options/headers. Passing unknown
          # keys in the `opts` hash becomes headers which can be Arrays and
          # cause Net::HTTP to raise when building the request.
          session = Stripe::Checkout::Session.retrieve({ id: session_id, expand: ["subscription"] })
          reconcile_session(session)
        rescue Stripe::StripeError => e
          Rails.logger.error("Stripe error retrieving session: #{e.class} #{e.message} - session_id class=#{session_id.class} value=#{session_id.inspect}")
          # ignore errors here, rely on webhook as fallback
        rescue => e
          Rails.logger.error("Unexpected error retrieving session: #{e.class} #{e.message} - session_id class=#{session_id.class} value=#{session_id.inspect}")
          Rails.logger.error(e.backtrace.join("\n"))
          raise
        end
      end
    end

    @subscribed = current_user.stripe_subscription_status.in?(%w[active trialing])

    @stripe_customer = nil
    @payment_methods = []
    @invoices = []
    @checkout_sessions = []
    @stripe_error = nil

    if current_user.stripe_customer_id.present?
      begin
        @stripe_customer = Stripe::Customer.retrieve(current_user.stripe_customer_id)
        @payment_methods = Stripe::PaymentMethod.list(customer: @stripe_customer.id, type: "card").data
        @invoices = Stripe::Invoice.list(customer: @stripe_customer.id, limit: 10).data

        sessions = Stripe::Checkout::Session.list(customer: @stripe_customer.id, limit: 10).data
        @checkout_sessions = sessions.map do |s|
          begin
            full = Stripe::Checkout::Session.retrieve(s.id)
            { id: full.id, mode: full.mode, payment_status: full.payment_status, subscription: full.subscription, url: full.url, amount_total: full.amount_total }
          rescue Stripe::StripeError
            { id: s.id, mode: s.mode, payment_status: s.payment_status, subscription: s.subscription, url: nil, amount_total: s.amount_total }
          end
        end
      rescue Stripe::StripeError => e
        @stripe_error = e.message
      end
    end
  end

  def create
    price_id = ENV["STRIPE_PRICE_ID"]
    unless price_id
      redirect_to root_path, alert: "STRIPE_PRICE_ID not configured"
      return
    end

    session = Stripe::Checkout::Session.create(
      {
        mode: "subscription",
        line_items: [ { price: price_id, quantity: 1 } ],
        success_url: subscription_url + "?session_id={CHECKOUT_SESSION_ID}",
        cancel_url: subscription_url,
        metadata: { user_id: current_user.id }
      }
    )

    redirect_to session.url, allow_other_host: true
  rescue Stripe::StripeError => e
    redirect_to subscription_path, alert: e.message
  end

  def destroy
    sub_id = current_user.stripe_subscription_id
    if sub_id.present?
      # Attempt immediate cancellation by issuing a DELETE to the subscription
      begin
        Stripe::Subscription.execute_resource_request(:delete, "#{Stripe::Subscription.resource_url}/#{sub_id}")
      rescue StandardError => e
        Rails.logger.error("Failed to DELETE subscription #{sub_id}: #{e.class} #{e.message}")
        # Fall back to scheduling cancellation at period end
        Stripe::Subscription.update(sub_id, { cancel_at_period_end: true })
      end
      current_user.update!(stripe_subscription_id: nil, stripe_subscription_status: "canceled")
      redirect_to subscription_path, notice: "Unsubscribed"
    else
      redirect_to subscription_path, alert: "No active subscription"
    end
  rescue Stripe::StripeError => e
    redirect_to subscription_path, alert: e.message
  end

  private

  def subscribed?
    # Not used; we rely on stored status or webhook reconciliation
    current_user.stripe_subscription_status.in?(%w[active trialing])
  end

  def reconcile_session(session)
    user = User.find_by(id: session.metadata.user_id)
    return unless user

    customer_id = session.customer
    subscription_id = session.subscription || (session.expires_at && session[:subscription])

    # If subscription not present on session object, try to expand
    if subscription_id.blank? && session.subscription
      subscription_id = session.subscription
    end

    if subscription_id.present?
      if subscription_id.is_a?(Stripe::Subscription)
        sub = subscription_id
        subscription_id_str = sub.id
      else
        sub = Stripe::Subscription.retrieve(subscription_id)
        subscription_id_str = sub.id
      end
      user.update!(stripe_customer_id: customer_id, stripe_subscription_id: subscription_id_str, stripe_subscription_status: sub.status)
    else
      user.update!(stripe_customer_id: customer_id)
    end
  rescue Stripe::StripeError
    nil
  end
end
