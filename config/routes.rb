Rails.application.routes.draw do
  root "inventario#index"
  get "login", to: "sesiones#new"
  post "login", to: "sesiones#create"
  delete "logout", to: "sesiones#destroy"
  get "inventario", to: "inventario#index"
  get "conciliacion", to: "conciliacion#index"
  get "reportes/inventario", to: "reportes#inventario", as: :reporte_inventario
  get "reportes/bandas", to: "reportes#bandas", as: :reporte_bandas
  get "reportes/maestro_detalle", to: "reportes#maestro_detalle", as: :reporte_maestro_detalle
  post "reportes/bandas/actualizar", to: "reportes#actualizar", as: :actualizar_reporte_bandas

  constraints(->(request) { User.find_by(id: request.session[:user_id])&.role == "admin" }) do
    mount Sidekiq::Web => "/sidekiq"
  end
  resources :movimientos, only: [:new, :create]

  resource :session, only: [:create, :destroy]
  resources :materials do
    get :nivel, on: :member
  end
  resources :movements, only: [:index, :create]
  get "up" => "rails/health#show", as: :rails_health_check
end