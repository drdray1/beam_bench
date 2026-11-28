defmodule BenchCore.Executors.Docker do
  @moduledoc """
  Runs a command inside the attempt image.

  Network defaults to `none` so the fixture cannot reach the internet.
  Pass `network: "beam_models"` (or another Docker network that can see
  only the inference server) when the harness must call a model.
  """

  def run(workdir, argv, opts \\ []) do
    image = Keyword.get(opts, :image, "beam_bench_runner:1.20.5")
    network = Keyword.get(opts, :network, "none")

    args =
      ["run", "--rm", "--network", network, "-v", workdir <> ":/work", "-w", "/work", image] ++
        argv

    System.cmd("docker", args, stderr_to_stdout: true)
  end

  @doc "Argument vector, without executing Docker. Useful in tests."
  def args(workdir, argv, opts \\ []) do
    image = Keyword.get(opts, :image, "beam_bench_runner:1.20.5")
    network = Keyword.get(opts, :network, "none")
    ["run", "--rm", "--network", network, "-v", workdir <> ":/work", "-w", "/work", image] ++ argv
  end
end
