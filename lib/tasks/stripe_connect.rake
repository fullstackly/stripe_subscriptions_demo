require_relative '../../config/environment' # Load Rails environment
include Rails.application.routes.url_helpers

namespace :stripe_connect do
  desc "Create Stripe Connect accounts for existing providers"
  task backfill_providers: :environment do
    Provider.where(stripe_account_id: nil).find_each do |provider|
      next if provider.email.blank? || provider.stripe_account_id.present?

      account = Stripe::Account.create({
        type: "express",
        country: "RO",
        email: provider.email,
        capabilities: {
          card_payments: { requested: true },
          transfers: { requested: true }
        }
      })

      provider.update!(stripe_account_id: account.id)

      puts "Created Connect account for Provider ##{provider.id} / #{provider.email}"
    rescue Stripe::StripeError => e
      puts "Failed to create Connect account for Provider ##{provider.id} / #{provider.email}: #{e.message}"
    end
  end

  desc "Generate onboarding link for a provider by email"
  task :create_onboarding_link, [:email] => :environment do |t, args|
    email = args[:email]

    if email.blank?
      puts "Please provide EMAIL=provider@example.com"
      exit 1
    end

    provider = Provider.find_by(email: email)

    if provider.nil?
      puts "Provider not found for email: #{email}"
      exit 1
    end

    if provider.stripe_account_id.blank?
      puts "Provider has no Stripe account. Create it first."
      exit 1
    end

    refresh_url = "http://localhost:3000/providers/#{provider.id}/stripe_refresh"
    return_url = "http://localhost:3000/providers/#{provider.id}/onboarding_complete"

    link = Stripe::AccountLink.create(
      account: provider.stripe_account_id,
      refresh_url: refresh_url,
      return_url: return_url,
      type: "account_onboarding"
    )

    puts "Onboarding link created:"
    puts link.url
  end

  desc "Prepare Users to migration from Stripe Platform to Stripe Connect billing"
  task :prepare_users_for_migration, [:email] => :environment do |t, args|
    email = args[:email]
    provider = Provider.find_by(email: email) if email.present?

    unless provider.present?
        puts "Please provide valid email of existing provider to migrate users for."
        exit 1
    end

    users_to_migrate = User.active_subscribers.not_yet_migrated

    users_to_migrate.find_each do |user|
        PrepareMigrationJob.perform_later(user.id, provider.id)
        puts "Enqueued migration preparation job for User ##{user.id} / #{user.email} to Provider ##{provider.id} / #{provider.email}"
    end
  end
end