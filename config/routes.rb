Rails.application.routes.draw do
  resources :orphanages, only: [:index, :new, :create, :destroy, :show]
end