Rails.application.routes.draw do
  root "dashboard#index"
  get "/trustfund/:id", to: "trustfund_profiles#show", as: :trustfund_profile
  post "/trustfund/:id/donation-requests", to: "trustfund_profiles#create", as: :create_trustfund_donation_request

  get "/dashboard", to: "dashboard#index", as: :dashboard
  get "/donation-verifications",
    to: "donation_verifications#index",
    as: :donation_verifications

get "/donation-verifications/:id",
    to: "donation_verifications#show",
    as: :donation_verification

post "/donation-verifications/:id/confirm",
     to: "donation_verifications#confirm",
     as: :confirm_donation_verification

post "/donation-verifications/:id/reject",
     to: "donation_verifications#reject",
     as: :reject_donation_verification
  post "/donation-management", to: "donation_pages#create", as: :create_donation_management
  get "/donation-management",
      to: "donation_pages#index",
      as: :donation_management

  get "/donation-management/new",
      to: "donation_pages#new",
      as: :new_donation_management


  mount Rswag::Ui::Engine => '/api-docs'
  mount Rswag::Api::Engine => '/api-docs'
  resources :orphanages, only: [:index, :new, :create, :show]

get "/orphanage-archives",
    to: "orphanage_archives#index",
    as: :orphanage_archives

post "/orphanages/:id/archive",
     to: "orphanage_archives#archive",
     as: :archive_orphanage

post "/orphanages/:id/restore",
     to: "orphanage_archives#restore",
     as: :restore_orphanage

  resources :donation_requests, only: [:index, :create, :show, :update, :destroy]

  resources :donations, only: [:index, :create, :show, :update, :destroy]

  get "/login", to: "sessions#new", as: :login
  post "/login", to: "sessions#create"
delete "/logout", to: "sessions#destroy"
end
