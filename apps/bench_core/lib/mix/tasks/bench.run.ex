defmodule Mix.Tasks.Bench.Run do
  @moduledoc """
  Runs tasks on this machine.

      mix bench.run --model mock --harness minimal_loop --tasks t01_add_cuisine

  `--executor remote` only queues attempts for a worker.
  `--executor docker` is recorded on the run; grading still uses the local
  Mix sandbox unless you wrap the fixture yourself with `BenchCore.Executors.Docker`.
  """

  use Mix.Task

  @shortdoc "Run benchmark tasks"

  @switches [
    model: :string,
    harness: :string,
    tasks: :string,
    executor: :string,
    k: :integer,
    seed: :integer
  ]

  @impl Mix.Task
  def run(args) do
    Mix.Task.run("app.start")
    {opts, _, _} = OptionParser.parse(args, strict: @switches)
    model = Keyword.get(opts, :model, "mock")
    harness = Keyword.get(opts, :harness, "minimal_loop")
    executor = Keyword.get(opts, :executor, "local")
    tasks = opts |> Keyword.get(:tasks, "") |> String.split(",", trim: true)

    {:ok, run} =
      BenchCore.Runs.create(%{
        name: "#{model} / #{harness}",
        model: model,
        harness: harness,
        executor: executor,
        seed: Keyword.get(opts, :seed, 1),
        temperature: 0.0,
        k: Keyword.get(opts, :k, 1),
        tasks: tasks,
        status: "running"
      })

    attempts = BenchCore.Runs.enqueue(run)

    if executor == "remote" do
      Mix.shell().info("queued #{length(attempts)} attempts on run #{run.id}")
    else
      Enum.each(attempts, fn attempt ->
        result = BenchCore.Runner.execute(attempt.id)

        Mix.shell().info(
          "#{result.task_id} composite=#{result.composite} status=#{result.status}"
        )
      end)
    end
  end
end
