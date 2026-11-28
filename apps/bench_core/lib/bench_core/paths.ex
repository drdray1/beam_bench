defmodule BenchCore.Paths do
  @moduledoc """
  Locations of fixtures, tasks, and the repository root.
  """

  def root do
    Application.get_env(:bench_core, :repo_root) ||
      Path.expand("../../../..", __DIR__)
  end

  def fixtures, do: Path.join(root(), "fixtures")
  def tasks, do: Path.join(root(), "tasks")
  def fixture(name), do: Path.join(fixtures(), name)
end
