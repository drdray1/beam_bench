defmodule BenchCore.Verify do
  @moduledoc """
  Proves each reference patch passes its hidden contract and each
  starting tree fails it.
  """

  alias BenchCore.Checks
  alias BenchCore.Sandbox
  alias BenchCore.Tasks.Loader

  @doc "Verifies every task, or the given ids."
  def run(ids \\ []) do
    ids
    |> Loader.select()
    |> Enum.map(&verify_task/1)
  end

  def verify_task(task) do
    start_dir = Sandbox.prepare(task)

    start_grade =
      try do
        Checks.grade(start_dir, task, compile: false, visible: false)
      after
        Sandbox.cleanup(start_dir)
      end

    start_failed = Checks.failing?(task, start_grade)

    ref_dir = Sandbox.prepare(task)
    Sandbox.apply_patch!(ref_dir, task.reference_patch)

    ref_grade =
      try do
        Checks.grade(ref_dir, task, compile: true, visible: true, format: true)
      after
        Sandbox.cleanup(ref_dir)
      end

    ref_passed =
      Checks.passing?(task, ref_grade) and ref_grade.compile_ok and ref_grade.visible_ok and
        ref_grade.format_ok

    %{
      id: task.id,
      start_failed: start_failed,
      reference_passed: ref_passed,
      start: summarize(start_grade),
      reference: summarize(ref_grade)
    }
  end

  defp summarize(grade) do
    %{
      compile_ok: grade.compile_ok,
      visible_ok: grade.visible_ok,
      hidden_ok: grade.hidden_ok,
      hidden_passed: grade.hidden_passed,
      hidden_total: grade.hidden_total,
      format_ok: grade.format_ok,
      commands: Enum.map(grade.commands, &Map.take(&1, [:name, :ok])),
      coverage: grade.coverage,
      mutations: grade.mutations,
      log_tail: grade.log |> String.split("\n") |> Enum.take(-40) |> Enum.join("\n")
    }
  end
end
