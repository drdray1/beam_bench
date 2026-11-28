defmodule Pantry.Application do
  # See https://elixir.hexdocs.pm/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      PantryWeb.Telemetry,
      Pantry.Repo,
      {DNSCluster, query: Application.get_env(:pantry, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: Pantry.PubSub},
      {Pantry.ObanStarter, oban_config()},
      # Start a worker by calling: Pantry.Worker.start_link(arg)
      # {Pantry.Worker, arg},
      # Start to serve requests, typically the last entry
      PantryWeb.Endpoint
    ]

    # See https://elixir.hexdocs.pm/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: Pantry.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    PantryWeb.Endpoint.config_change(changed, removed)
    :ok
  end

  defp oban_config do
    Application.fetch_env!(:pantry, Oban)
    |> Keyword.update(:plugins, [], fn plugins ->
      Enum.map(plugins, fn
        {Oban.Plugins.Cron, opts} ->
          {Oban.Plugins.Cron, Keyword.put(opts, :crontab, Pantry.ObanConfig.crontab())}

        other ->
          other
      end)
    end)
  end
end
