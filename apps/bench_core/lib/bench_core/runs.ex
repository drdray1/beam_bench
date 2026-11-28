defmodule BenchCore.Runs do
  @moduledoc """
  Creates runs, queues attempts, and reads the leaderboard.
  """

  import Ecto.Query

  alias BenchCore.Attempt
  alias BenchCore.HardwareProfile
  alias BenchCore.Repo
  alias BenchCore.Run
  alias BenchCore.Tasks.Loader
  alias BenchCore.WorkerRecord

  def create(attrs) do
    %Run{}
    |> Run.changeset(attrs)
    |> Repo.insert()
  end

  def get_run!(id),
    do: Repo.get!(Run, id) |> Repo.preload([:hardware_profile, attempts: :trace_events])

  def list_runs do
    Repo.all(
      from r in Run, order_by: [desc: r.inserted_at], preload: [:hardware_profile, :attempts]
    )
  end

  def list_hardware do
    Repo.all(from h in HardwareProfile, order_by: [asc: h.label])
  end

  def list_workers do
    Repo.all(
      from w in WorkerRecord,
        order_by: [desc: w.last_seen_at, desc: w.inserted_at],
        preload: [:hardware_profile]
    )
  end

  @doc """
  Inserts one attempt per task per k. Local and docker executors are
  returned so the caller can run them; remote attempts stay queued.
  """
  def enqueue(%Run{} = run) do
    task_ids = if run.tasks == [], do: Enum.map(Loader.all(), & &1.id), else: run.tasks

    Enum.flat_map(task_ids, fn task_id ->
      Enum.map(1..run.k, fn k ->
        {:ok, attempt} =
          %Attempt{}
          |> Attempt.changeset(%{run_id: run.id, task_id: task_id, k_index: k, status: "queued"})
          |> Repo.insert()

        attempt
      end)
    end)
  end

  def claim_remote do
    Repo.transaction(fn ->
      query =
        from a in Attempt,
          join: r in assoc(a, :run),
          where: a.status == "queued" and r.executor == "remote",
          limit: 1,
          lock: "FOR UPDATE SKIP LOCKED"

      case Repo.one(query) do
        nil ->
          nil

        attempt ->
          {:ok, attempt} = attempt |> Attempt.changeset(%{status: "running"}) |> Repo.update()
          Repo.preload(attempt, :run)
      end
    end)
  end

  def register_worker(attrs) do
    %WorkerRecord{}
    |> WorkerRecord.changeset(attrs)
    |> Repo.insert()
  end

  def leaderboard do
    from(a in Attempt,
      join: r in assoc(a, :run),
      left_join: h in assoc(r, :hardware_profile),
      where: a.status == "completed",
      group_by: [r.model, r.harness, h.label],
      select: %{
        model: r.model,
        harness: r.harness,
        hardware: h.label,
        attempts: count(a.id),
        avg_composite: avg(a.composite),
        avg_pass_rate: avg(a.pass_rate),
        avg_cost: avg(a.cost_usd),
        avg_tokens_per_sec: avg(a.tokens_per_sec),
        avg_wall_ms: avg(a.wall_ms)
      },
      order_by: [desc: avg(a.composite)]
    )
    |> Repo.all()
  end

  def heatmap do
    from(a in Attempt,
      join: r in assoc(a, :run),
      where: a.status == "completed",
      group_by: [a.task_id, r.model, r.harness],
      select: %{
        task_id: a.task_id,
        model: r.model,
        harness: r.harness,
        avg_composite: avg(a.composite),
        pass_at_1:
          fragment("max(case when ? >= 1.0 and ? = 1 then 1 else 0 end)", a.pass_rate, a.k_index)
      }
    )
    |> Repo.all()
  end
end
