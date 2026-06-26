Rails.application.routes.draw do
  resources :providers do
    member do
      get :onboarding_complete
      get :stripe_refresh
    end
  end
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Devise user routes
  devise_for :users

  resource :subscription, only: [:show, :create, :destroy]

  post "/stripe/webhook", to: "stripe_webhooks#receive"

  post "/login", to: "api/authentication#login"

  # Defines the root path route ("/")
  root "home#index"
end
