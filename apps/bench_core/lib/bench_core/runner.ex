defmodule BenchCore.Runner do
  @moduledoc """
  Runs one attempt: sandbox, harness, grade, persist.
  """

  import Ecto.Query

  alias BenchCore.Attempt
  alias BenchCore.Checks
  alias BenchCore.Hardware
  alias BenchCore.Metric
  alias BenchCore.Repo
  alias BenchCore.Sandbox
  alias BenchCore.Scoring
  alias BenchCore.Tasks.Loader
  alias BenchCore.TraceEvent

  @doc "Executes the attempt id and stores the score."
  def execute(attempt_id) do
    attempt = Repo.get!(Attempt, attempt_id) |> Repo.preload(:run)
    task = Loader.get!(attempt.task_id)
    dir = Sandbox.prepare(task)
    mark(attempt, "running")
    broadcast(attempt, "running")
    started = System.monotonic_time(:millisecond)

    try do
      adapter = BenchHarness.adapter!(attempt.run.harness)

      context = %{
        workdir: dir,
        prompt: task.prompt,
        model: attempt.run.model,
        task_id: task.id,
        timeout_seconds: task.timeout_seconds,
        seed: attempt.run.seed,
        temperature: attempt.run.temperature,
        endpoint: attempt.run |> endpoint()
      }

      case adapter.prepare(context) do
        :ok ->
          case adapter.run(context) do
            {:ok, outcome} ->
              _ = collect(adapter, context)
              finish(attempt, task, dir, outcome, started)

            {:error, reason} ->
              fail(attempt, inspect(reason), started)
          end

        {:error, reason} ->
          fail(attempt, inspect(reason), started)
      end
    rescue
      error ->
        fail(attempt, Exception.format(:error, error, __STACKTRACE__), started)
    after
      Sandbox.cleanup(dir)
    end
  end

  defp finish(attempt, task, dir, outcome, started) do
    grade = Checks.grade(dir, task, compile: true, visible: true, format: true)
    changed = Sandbox.changed_files(dir)
    scope = Checks.out_of_scope(changed, task.allowed_paths)

    quality = %{
      format_ok: grade.format_ok,
      credo_delta: 0,
      out_of_scope: length(scope),
      diff_lines: Sandbox.diff_lines(dir)
    }

    scored = Scoring.score(grade, quality)
    wall = System.monotonic_time(:millisecond) - started
    usage = outcome.usage || %{}
    input = Map.get(usage, :input_tokens) || Map.get(usage, "input_tokens") || 0
    output = Map.get(usage, :output_tokens) || Map.get(usage, "output_tokens") || 0
    cost = Map.get(usage, :cost_usd) || Map.get(usage, "cost_usd")
    tokens_per_sec = if wall > 0, do: output / (wall / 1000), else: 0.0

    efficiency = %{
      "input_tokens" => input,
      "output_tokens" => output,
      "cost_usd" => cost,
      "wall_ms" => wall,
      "tokens_per_sec" => tokens_per_sec,
      "turns" => outcome.turns,
      "tool_calls" => outcome.tool_calls,
      "time_to_first_edit_ms" => outcome[:time_to_first_edit_ms]
    }

    {:ok, attempt} =
      attempt
      |> Attempt.changeset(%{
        status: "completed",
        gates: %{"compile" => grade.compile_ok, "visible_tests" => grade.visible_ok},
        hidden_passed: grade.hidden_passed,
        hidden_total: grade.hidden_total,
        pass_rate: scored.pass_rate,
        quality: stringify(quality),
        efficiency: efficiency,
        composite: scored.composite,
        cost_usd: cost,
        wall_ms: wall,
        tokens_per_sec: tokens_per_sec,
        input_tokens: input,
        output_tokens: output,
        diff: Sandbox.diff(dir),
        log: String.slice(grade.log, -20_000, 20_000)
      })
      |> Repo.update()

    store_trace(attempt, outcome.trace || [])
    store_metrics(attempt, efficiency)
    maybe_hardware(attempt)
    broadcast(attempt, "completed")
    refresh_run(attempt.run_id)
    attempt
  end

  defp fail(attempt, reason, started) do
    wall = System.monotonic_time(:millisecond) - started

    {:ok, attempt} =
      attempt
      |> Attempt.changeset(%{status: "failed", error: reason, wall_ms: wall})
      |> Repo.update()

    broadcast(attempt, "failed")
    refresh_run(attempt.run_id)
    attempt
  end

  defp store_trace(attempt, events) do
    events
    |> Enum.with_index(1)
    |> Enum.each(fn {event, seq} ->
      %TraceEvent{}
      |> TraceEvent.changeset(%{
        attempt_id: attempt.id,
        seq: seq,
        kind: event["kind"] || "message",
        payload: event
      })
      |> Repo.insert!()
    end)
  end

  defp store_metrics(attempt, efficiency) do
    Enum.each(efficiency, fn
      {_key, nil} ->
        :ok

      {key, value} when is_number(value) ->
        %Metric{}
        |> Metric.changeset(%{attempt_id: attempt.id, name: to_string(key), value: value * 1.0})
        |> Repo.insert!()

      _ ->
        :ok
    end)
  end

  defp maybe_hardware(attempt) do
    run = Repo.preload(attempt, :run).run

    if run.hardware_profile_id == nil do
      {:ok, profile} = Hardware.capture() |> Hardware.persist()
      run |> Ecto.Changeset.change(hardware_profile_id: profile.id) |> Repo.update!()
    end
  end

  defp refresh_run(run_id) do
    alias BenchCore.Run

    statuses =
      Attempt
      |> where(run_id: ^run_id)
      |> select([a], a.status)
      |> Repo.all()

    status =
      cond do
        Enum.any?(statuses, &(&1 in ["queued", "running"])) -> "running"
        Enum.all?(statuses, &(&1 == "completed")) -> "completed"
        true -> "finished"
      end

    Run |> Repo.get!(run_id) |> Ecto.Changeset.change(status: status) |> Repo.update!()
  end

  defp mark(attempt, status) do
    attempt |> Attempt.changeset(%{status: status}) |> Repo.update!()
  end

  defp broadcast(attempt, status) do
    Phoenix.PubSub.broadcast(
      BenchCore.PubSub,
      "runs:#{attempt.run_id}",
      {:attempt, attempt.id, status}
    )

    Phoenix.PubSub.broadcast(
      BenchCore.PubSub,
      "bench:dashboard",
      {:attempt, attempt.run_id, status}
    )
  end

  defp collect(adapter, context) do
    if function_exported?(adapter, :collect, 1) do
      adapter.collect(context)
    else
      :ok
    end
  end

  defp endpoint(run) do
    if run.model == "mock", do: nil, else: System.get_env("BENCH_OPENAI_BASE_URL")
  end

  defp stringify(map) do
    Map.new(map, fn {key, value} -> {to_string(key), value} end)
  end
end
