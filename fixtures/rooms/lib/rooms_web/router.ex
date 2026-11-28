defmodule RoomsWeb.Router do
  use RoomsWeb, :router

  import RoomsWeb.UserAuth

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {RoomsWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug :fetch_current_scope
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", RoomsWeb do
    pipe_through :browser

    get "/", PageController, :home
    get "/users/log-in", UserSessionController, :new
    post "/users/log-in", UserSessionController, :create
    delete "/users/log-out", UserSessionController, :delete
    get "/users/register", UserRegistrationController, :new
    post "/users/register", UserRegistrationController, :create
  end

  scope "/", RoomsWeb do
    pipe_through :browser

    live_session :authenticated, on_mount: [{RoomsWeb.UserAuth, :require_authenticated}] do
      live "/rooms", RoomLive.Index, :index
      live "/rooms/:id", RoomLive.Show, :show
    end
  end

  # Other scopes may use custom stacks.
  # scope "/api", RoomsWeb do
  #   pipe_through :api
  # end
end
