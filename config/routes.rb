Rails.application.routes.draw do
  devise_for :users, path: "", path_names: {
    sign_in: "login",
    sign_out: "logout",
    sign_up: "signup",
    password: "password"
  }, controllers: {
    sessions: "users/sessions",
    registrations: "users/registrations",
    passwords: "users/passwords"
  }

  root "dashboard#index"

  get "dashboard", to: "dashboard#index", as: :dashboard

  resources :users, only: [ :index, :show, :new, :create, :edit, :update, :destroy ] do
    member do
      get :profile
    end
  end

  resource :profile, only: [ :show, :edit, :update ]

  resources :teams

  # チームメンバー管理（チームリーダー用）
  resources :team_members, only: [ :index, :new, :create, :destroy ] do
    member do
      get :assignments       # プロジェクト割当一覧
      post :assign_project   # プロジェクト割当
      patch :update_assignment  # 割当時間変更
      delete :remove_assignment # 割当解除
    end
  end
  resources :departments, only: [ :index, :show ]

  resources :projects do
    resources :project_members, only: [ :create, :destroy ], shallow: true
  end

  resources :work_records, only: [ :index, :create, :update, :destroy ]
  resources :work_plans, only: [ :index, :create, :update ] do
    collection do
      post :upsert
    end
  end

  resources :allocation_requests do
    resources :chat_messages, only: [ :create ], shallow: true
    resources :recommendations, only: [ :create, :update ],
              controller: "allocation_recommendations", shallow: true
    member do
      get :assign
      patch :approve
      patch :reject
    end
  end


  # 全社リソース（管理者のみ）
  get "company_resources", to: "company_resources#index"

  # マスタ管理（管理者のみ）
  get "admin", to: "admin#index", as: :admin

  # 過去実績
  get "work_history", to: "work_records#history"

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
end
