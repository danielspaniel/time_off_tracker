Rails.application.routes.draw do
  mount Rswag::Ui::Engine => "/api-docs"
  mount Rswag::Api::Engine => "/api-docs"
  devise_for :users

  resources :time_off_requests do
    member do
      patch :approve
      patch :deny
    end
    collection do
      get :team_availability
    end
  end

  resources :leave_balances, only: [ :index, :edit, :update ]
  resources :company_dates
  resources :reports, only: [ :index ]

  resources :calendar, only: [ :index ], controller: "calendar" do
    get :events, on: :collection
  end

  namespace :api do
    namespace :v1 do
      resources :time_off_requests, only: [ :index, :show ]
    end
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  root "dashboards#index"
end
