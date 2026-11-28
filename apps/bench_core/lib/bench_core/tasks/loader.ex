defmodule BenchCore.Tasks.Loader do
  @moduledoc """
  Loads `tasks/<id>/task.yaml` plus the prompt and check files.
  """

  alias BenchCore.Paths
  alias BenchCore.Tasks.Spec

  @doc "All tasks, sorted by id."
  def all do
    Paths.tasks()
    |> Path.join("*/task.yaml")
    |> Path.wildcard()
    |> Enum.map(&load_file/1)
    |> Enum.sort_by(& &1.id)
  end

  @doc "One task by id."
  def get!(id) do
    case Enum.find(all(), &(&1.id == id)) do
      nil -> raise ArgumentError, "unknown task #{id}"
      task -> task
    end
  end

  @doc "Loads ids, or every task when `ids` is empty."
  def select(ids) when ids in [nil, []] do
    all()
  end

  def select(ids) do
    Enum.map(ids, &get!/1)
  end

  defp load_file(path) do
    dir = Path.dirname(path)
    data = read_yaml(path)
    checks_path = Path.join(dir, "checks.yaml")

    checks =
      if File.exists?(checks_path), do: read_yaml(checks_path), else: %{}

    %Spec{
      id: fetch(data, "id"),
      title: fetch(data, "title"),
      fixture: fetch(data, "fixture"),
      tier: fetch(data, "tier"),
      tags: Map.get(data, "tags", []),
      timeout_seconds: Map.get(data, "timeout_seconds", 900),
      allowed_paths: Map.get(data, "allowed_paths", []),
      prompt: File.read!(Path.join(dir, "prompt.md")),
      dir: dir,
      start_patch: patch_path(dir, Map.get(data, "start_patch")),
      reference_patch: patch_path(dir, Map.get(data, "reference_patch", "reference.patch")),
      checks: checks
    }
  end

  defp patch_path(_dir, nil), do: nil
  defp patch_path(_dir, false), do: nil

  defp patch_path(dir, name) do
    path = Path.join(dir, name)
    if File.exists?(path), do: path
  end

  defp read_yaml(path) do
    YamlElixir.read_from_file!(path)
  end

  defp fetch(map, key) do
    Map.fetch!(map, key)
  end
end
