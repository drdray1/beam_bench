defmodule BenchCore.Export do
  @moduledoc """
  Writes attempts as JSONL. One JSON object per line.
  """

  alias BenchCore.Repo
  alias BenchCore.Run

  def run_to_iodata(run_id) do
    run = Repo.get!(Run, run_id) |> Repo.preload(attempts: :trace_events)

    run.attempts
    |> Enum.map(fn attempt ->
      Jason.encode!(%{
        run_id: run.id,
        model: run.model,
        harness: run.harness,
        task_id: attempt.task_id,
        status: attempt.status,
        composite: attempt.composite,
        pass_rate: attempt.pass_rate,
        gates: attempt.gates,
        quality: attempt.quality,
        efficiency: attempt.efficiency,
        trace: Enum.map(attempt.trace_events, & &1.payload)
      })
    end)
    |> Enum.intersperse("\n")
  end

  def write(run_id, path) do
    File.write!(path, run_to_iodata(run_id))
    path
  end
end
