class StripeWebhooksController < ApplicationController
  skip_before_action :verify_authenticity_token

  def receive
    payload = request.body.read
    sig_header = request.env["HTTP_STRIPE_SIGNATURE"]
    webhook_secret = ENV["STRIPE_WEBHOOK_SECRET"]

    begin
      event = if webhook_secret.present?
        Stripe::Webhook.construct_event(payload, sig_header, webhook_secret)
      else
        Stripe::Event.construct_from(JSON.parse(payload, symbolize_names: true))
      end
    rescue JSON::ParserError => e
      render plain: "Invalid payload", status: 400 and return
    rescue Stripe::SignatureVerificationError => e
      render plain: "Invalid signature", status: 400 and return
    end

    case event.type
    when "checkout.session.completed"
      session = event.data.object
      handle_checkout_session(session)
    when "customer.subscription.updated", "customer.subscription.created"
      subscription = event.data.object
      handle_subscription_update(subscription)
    when "customer.subscription.deleted"
      subscription = event.data.object
      handle_subscription_deleted(subscription)
    end

    render plain: "ok"
  end

  private

  def handle_checkout_session(session)
    user_id = session.metadata && session.metadata.user_id
    user = User.find_by(id: user_id)
    return unless user

    customer_id = session.customer
    subscription_id = session.subscription

    if subscription_id.present?
      sub = Stripe::Subscription.retrieve(subscription_id)
      user.update!(stripe_customer_id: customer_id, stripe_subscription_id: subscription_id, stripe_subscription_status: sub.status)
    else
      user.update!(stripe_customer_id: customer_id)
    end
  rescue Stripe::StripeError
    nil
  end

  def handle_subscription_update(subscription)
    customer_id = subscription.customer
    user = User.find_by(stripe_customer_id: customer_id)
    return unless user

    user.update!(stripe_subscription_id: subscription.id, stripe_subscription_status: subscription.status)
  end

  def handle_subscription_deleted(subscription)
    customer_id = subscription.customer
    user = User.find_by(stripe_customer_id: customer_id)
    return unless user

    user.update!(stripe_subscription_id: nil, stripe_subscription_status: subscription.status)
  end
end
