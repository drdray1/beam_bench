defmodule Mix.Tasks.Bench.Export do
  @moduledoc """
  Writes a run as JSONL.

      mix bench.export --run 1 --out results.jsonl
  """

  use Mix.Task

  @shortdoc "Export a run as JSONL"
  @switches [run: :integer, out: :string]

  @impl Mix.Task
  def run(args) do
    Mix.Task.run("app.start")
    {opts, _, _} = OptionParser.parse(args, strict: @switches)
    run_id = Keyword.fetch!(opts, :run)
    path = Keyword.get(opts, :out, "run-#{run_id}.jsonl")
    BenchCore.Export.write(run_id, path)
    Mix.shell().info("wrote #{path}")
  end
end
