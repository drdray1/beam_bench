defmodule BenchCore.Release do
  @moduledoc """
  Database tasks for the production release.

  Mix is not available in the image. Run migrations with:

      bin/beam_bench eval "BenchCore.Release.migrate"

  Roll back to a migration version with:

      bin/beam_bench eval "BenchCore.Release.rollback(20260102000000)"

  Example scores are not loaded here. `mix bench.seed` is local only.
  """

  @app :bench_core

  @doc "Migrate the bench database up."
  def migrate do
    load_app()

    for repo <- repos() do
      {:ok, _, _} = Ecto.Migrator.with_repo(repo, &Ecto.Migrator.run(&1, :up, all: true))
    end

    :ok
  end

  @doc "Roll the bench database back to `version`."
  def rollback(version) when is_integer(version) do
    load_app()

    {:ok, _, _} =
      Ecto.Migrator.with_repo(BenchCore.Repo, &Ecto.Migrator.run(&1, :down, to: version))

    :ok
  end

  defp repos do
    Application.fetch_env!(@app, :ecto_repos)
  end

  defp load_app do
    Application.load(@app)
  end
end
