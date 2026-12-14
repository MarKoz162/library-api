Rails.application.routes.draw do
  resources :books, only: %i[index show create destroy] do
    member do
      post :borrow
      post :return, action: :return_book
    end
  end

  resources :readers, only: %i[index show create]

  get "up" => "rails/health#show", as: :rails_health_check
end
