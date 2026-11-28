Rails.application.routes.draw do
  resources :orphanages, only: [:index, :new, :create, :destroy, :show]

  resources :donation_requests, only: [:create]
end