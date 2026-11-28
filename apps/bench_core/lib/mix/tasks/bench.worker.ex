defmodule Mix.Tasks.Bench.Worker do
  @moduledoc """
  Remote worker. Registers, then pulls queued attempts whose executor is
  `remote`, runs them in a local sandbox, and posts the result.

      BENCH_COORDINATOR_URL=http://10.0.0.2:4000 \\
      BENCH_WORKER_TOKEN=secret \\
      mix bench.worker
  """

  use Mix.Task

  alias BenchCore.Hardware
  alias BenchCore.Runner
  alias BenchCore.Worker.Client

  @shortdoc "Pull and run attempts from a coordinator"

  @impl Mix.Task
  def run(_args) do
    Mix.Task.run("app.start")
    url = System.get_env("BENCH_COORDINATOR_URL") || "http://127.0.0.1:4000"
    token = System.get_env("BENCH_WORKER_TOKEN") || "dev-worker-token"
    name = System.get_env("BENCH_WORKER_NAME") || hostname()
    hardware = Hardware.capture(%{label: name})
    Client.register(url, token, name, hardware)
    Mix.shell().info("worker #{name} polling #{url}")
    poll(url, token, name)
  end

  defp poll(url, token, name) do
    case Client.claim(url, token) do
      {:ok, %{status: 200, body: %{"attempt" => nil}}} ->
        Process.sleep(2_000)
        poll(url, token, name)

      {:ok, %{status: 200, body: %{"attempt" => attempt}}} ->
        Mix.shell().info("claimed attempt #{attempt["id"]} task #{attempt["task_id"]}")
        result = Runner.execute(attempt["id"])

        Client.complete(url, token, attempt["id"], %{
          status: result.status,
          composite: result.composite
        })

        poll(url, token, name)

      other ->
        Mix.shell().error("claim failed: #{inspect(other)}")
        Process.sleep(5_000)
        poll(url, token, name)
    end
  end

  defp hostname do
    {:ok, name} = :inet.gethostname()
    to_string(name)
  end
end
