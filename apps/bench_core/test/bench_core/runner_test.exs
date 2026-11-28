defmodule BenchCore.RunnerTest do
  use BenchCore.DataCase, async: false

  test "the minimal loop replays a mock recording for t01" do
    {:ok, run} =
      BenchCore.Runs.create(%{
        name: "mock t01",
        model: "mock",
        harness: "minimal_loop",
        executor: "local",
        status: "running",
        tasks: ["t01_add_cuisine"],
        k: 1,
        seed: 1,
        temperature: 0.0
      })

    [attempt] = BenchCore.Runs.enqueue(run)
    result = BenchCore.Runner.execute(attempt.id)

    assert result.status == "completed"
    assert result.hidden_total > 0
    assert result.hidden_passed == result.hidden_total
    assert result.composite > 0
    assert Repo.aggregate(BenchCore.TraceEvent, :count) > 0
  end
end
