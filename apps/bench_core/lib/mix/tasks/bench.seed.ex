defmodule Mix.Tasks.Bench.Seed do
  @moduledoc """
  Inserts example runs so the dashboard renders before any model is called.

      mix bench.seed
  """

  use Mix.Task

  @shortdoc "Seed example leaderboard rows"

  @impl Mix.Task
  def run(_args) do
    Mix.Task.run("app.start")
    BenchCore.Seed.insert!()
    Mix.shell().info("seeded example runs")
  end
end
