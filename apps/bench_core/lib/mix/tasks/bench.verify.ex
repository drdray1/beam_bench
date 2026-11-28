defmodule Mix.Tasks.Bench.Verify do
  @moduledoc """
  Applies every reference patch and checks the hidden contract.

      mix bench.verify
      mix bench.verify --tasks t01_add_cuisine,t02_live_validation
  """

  use Mix.Task

  @shortdoc "Verify reference patches and starting states"
  @switches [tasks: :string]

  @impl Mix.Task
  def run(args) do
    Mix.Task.run("app.start")
    {opts, _, _} = OptionParser.parse(args, strict: @switches)
    ids = opts |> Keyword.get(:tasks, "") |> String.split(",", trim: true)
    results = BenchCore.Verify.run(ids)
    failures = Enum.reject(results, &(&1.start_failed and &1.reference_passed))

    Enum.each(results, fn result ->
      flag = if result.start_failed and result.reference_passed, do: "ok", else: "FAIL"
      Mix.shell().info("#{flag} #{result.id}")
    end)

    if failures != [] do
      Enum.each(failures, fn failure ->
        Mix.shell().error("""
        #{failure.id}
        start_failed=#{failure.start_failed} reference_passed=#{failure.reference_passed}
        #{failure.reference.log_tail}
        """)
      end)

      Mix.raise("#{length(failures)} task(s) failed verification")
    end
  end
end
