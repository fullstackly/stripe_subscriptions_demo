class ProvidersController < ApplicationController
  before_action :fetch_provider

  def onboarding_complete
    account = Stripe::Account.retrieve(@provider.stripe_account_id)

    @provider.update!(
      charges_enabled: account.charges_enabled,
      payouts_enabled: account.payouts_enabled,
      details_submitted: account.details_submitted
    ) if account.present?
  end

  def stripe_refresh
    link = Stripe::AccountLink.create(
      account: @provider.stripe_account_id,
      refresh_url: providers_stripe_refresh_url(@provider),
      return_url: providers_onboarding_complete_url(@provider),
      type: "account_onboarding"
    )

    redirect_to link.url, allow_other_host: true
  end

  private 

  def fetch_provider
    @provider = Provider.find(params[:id])
  end
end
