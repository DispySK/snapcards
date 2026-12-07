Rails.application.routes.draw do
  root "decks#index"

  resources :decks, only: %i[index show update destroy] do
    resources :cards, only: %i[create edit update destroy]

    resource :study, only: %i[show create update]

    resources :quiz_attempts, only: %i[create show update] do
      member { patch :advance }
    end
  end

  resources :scans, only: %i[new create]

  get "up" => "rails/health#show", as: :rails_health_check
end
