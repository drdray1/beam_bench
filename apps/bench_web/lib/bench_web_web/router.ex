defmodule BenchWeb.Router do
  use BenchWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {BenchWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
    plug BenchWeb.Plugs.WorkerAuth
  end

  pipeline :health do
    plug :accepts, ["json"]
  end

  scope "/", BenchWeb do
    pipe_through :health

    get "/health", HealthController, :show
  end

  scope "/", BenchWeb do
    pipe_through :browser

    live "/", LeaderboardLive, :index
    live "/tasks", HeatmapLive, :index
    live "/runs/:id", RunLive, :show
    live "/attempts/:id", AttemptLive, :show
  end

  scope "/api", BenchWeb do
    pipe_through :api

    post "/workers/register", WorkerController, :register
    post "/workers/heartbeat", WorkerController, :heartbeat
    post "/attempts/claim", AttemptController, :claim
    post "/attempts/:id/complete", AttemptController, :complete
    post "/attempts/:id/progress", AttemptController, :progress
  end
end
