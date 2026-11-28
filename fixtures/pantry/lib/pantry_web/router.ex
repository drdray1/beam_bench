defmodule PantryWeb.Router do
  use PantryWeb, :router

  import PantryWeb.UserAuth

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {PantryWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug :fetch_current_scope
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", PantryWeb do
    pipe_through :browser

    get "/", PageController, :home
    get "/users/log-in", UserSessionController, :new
    post "/users/log-in", UserSessionController, :create
    delete "/users/log-out", UserSessionController, :delete
    get "/users/register", UserRegistrationController, :new
    post "/users/register", UserRegistrationController, :create
  end

  scope "/", PantryWeb do
    pipe_through :browser

    live_session :authenticated, on_mount: [{PantryWeb.UserAuth, :require_authenticated}] do
      live "/recipes", RecipeLive.Index, :index
      live "/recipes/new", RecipeLive.Form, :new
      live "/recipes/:id", RecipeLive.Show, :show
      live "/recipes/:id/edit", RecipeLive.Form, :edit
      live "/recipes/:id/studio", RecipeLive.Studio, :show
      live "/admin/recipes", AdminLive.Recipes, :index
    end
  end

  # Other scopes may use custom stacks.
  # scope "/api", PantryWeb do
  #   pipe_through :api
  # end
end
