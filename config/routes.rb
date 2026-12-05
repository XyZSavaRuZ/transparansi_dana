Rails.application.routes.draw do
  resources :orphanages, only: [:index, :new, :create, :destroy, :show]

  resources :donation_requests, only: [:index, :create, :show, :update, :destroy]

  post "/login", to: "sessions#create"
delete "/logout", to: "sessions#destroy"
end