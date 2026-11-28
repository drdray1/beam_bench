defmodule BenchCore.Workers.RunAttempt do
  @moduledoc """
  Oban worker that executes one local or docker attempt on the coordinator.
  """

  use Oban.Worker, queue: :attempts, max_attempts: 1

  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"attempt_id" => attempt_id}}) do
    BenchCore.Runner.execute(attempt_id)
    :ok
  end
end
