defmodule BenchWeb.AttemptController do
  use BenchWeb, :controller

  alias BenchCore.Attempt
  alias BenchCore.Repo
  alias BenchCore.Runs

  def claim(conn, _params) do
    case Runs.claim_remote() do
      {:ok, nil} ->
        json(conn, %{attempt: nil})

      {:ok, attempt} ->
        json(conn, %{
          attempt: %{
            id: attempt.id,
            task_id: attempt.task_id,
            model: attempt.run.model,
            harness: attempt.run.harness,
            seed: attempt.run.seed,
            temperature: attempt.run.temperature
          }
        })
    end
  end

  def complete(conn, %{"id" => id} = params) do
    attempt = Repo.get!(Attempt, id)

    attrs = %{
      status: params["status"] || "completed",
      composite: params["composite"] || 0.0,
      pass_rate: params["pass_rate"] || 0.0,
      hidden_passed: params["hidden_passed"] || 0,
      hidden_total: params["hidden_total"] || 0,
      diff: params["diff"],
      log: params["log"],
      error: params["error"],
      gates: params["gates"] || %{},
      quality: params["quality"] || %{},
      efficiency: params["efficiency"] || %{},
      cost_usd: params["cost_usd"],
      wall_ms: params["wall_ms"],
      tokens_per_sec: params["tokens_per_sec"],
      input_tokens: params["input_tokens"],
      output_tokens: params["output_tokens"]
    }

    {:ok, _} = attempt |> Attempt.changeset(attrs) |> Repo.update()

    Phoenix.PubSub.broadcast(
      BenchCore.PubSub,
      "runs:#{attempt.run_id}",
      {:attempt, attempt.id, attrs.status}
    )

    json(conn, %{ok: true})
  end

  def progress(conn, %{"id" => id} = params) do
    attempt = Repo.get!(Attempt, id)
    status = params["status"] || "running"

    Phoenix.PubSub.broadcast(
      BenchCore.PubSub,
      "runs:#{attempt.run_id}",
      {:attempt, attempt.id, status}
    )

    json(conn, %{ok: true})
  end
end
