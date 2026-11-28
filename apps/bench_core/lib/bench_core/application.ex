defmodule BenchCore.Application do
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children =
      [
        BenchCore.Repo,
        {Phoenix.PubSub, name: BenchCore.PubSub},
        {BenchCore.ObanStarter, oban_config()}
      ]

    Supervisor.start_link(children, strategy: :one_for_one, name: BenchCore.Supervisor)
  end

  @doc false
  def oban_config, do: Application.fetch_env!(:bench_core, Oban)
end
