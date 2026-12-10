Rails.application.routes.draw do
  mount Rswag::Ui::Engine => '/api-docs'
  mount Rswag::Api::Engine => '/api-docs'
  resources :orphanages, only: [:index, :new, :create, :destroy, :show]

  resources :donation_requests, only: [:index, :create, :show, :update, :destroy]

  post "/login", to: "sessions#create"
delete "/logout", to: "sessions#destroy"
end