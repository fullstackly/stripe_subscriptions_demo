class PrepareMigrationJob < ApplicationJob
  queue_as :default

  def perform(user_id, provider_id)
    PrepareMigrationService.call(user_id: user_id, provider_id: provider_id)
  end
end