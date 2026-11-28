defmodule BenchWeb.AgentPrompt do
  @moduledoc """
  A self-contained prompt a coding agent can paste in and run.

  The text is built from the repo's toolchain file, harness registry, and
  task list. It never includes a real worker token.
  """

  alias BenchCore.Paths
  alias BenchCore.Tasks.Loader

  @repo "https://github.com/drdray1/beam_bench"
  @token_placeholder "replace-me"
  @runner_image "beam_bench_runner:1.20.5"
  @stubs MapSet.new(["aider", "codex_cli", "cursor_cli"])

  @doc "Prompt text for the given harness, model, mode, and tasks."
  def build(opts \\ []) do
    harness = Keyword.get(opts, :harness, "minimal_loop")
    model = Keyword.get(opts, :model, "mock")
    mode = opts |> Keyword.get(:mode, :local) |> normalize_mode()
    tasks = Keyword.get(opts, :tasks, [])
    url = Keyword.get(opts, :coordinator_url, coordinator_url())

    """
    You are benchmarking yourself with beam_bench, a public suite of multi-file Phoenix LiveView tasks. Do the work in a fresh clone. Do not invent scores.

    ## Clone
    git clone #{@repo}
    cd beam_bench

    ## Toolchain
    Install the versions pinned in `.tool-versions` (asdf, mise, or the same versions by hand):

    #{toolchain()}
    Also install Postgres 16 (user `postgres`, password `postgres`) and Docker.

    Build the attempt runner image:

    docker build -t #{@runner_image} -f docker/runner/Dockerfile .

    ## Setup
    mix deps.get
    mix ecto.create
    mix ecto.migrate
    mix bench.verify

    `mix bench.verify` must pass before you treat the checkout as ready. It checks that each reference patch passes and each starting state fails.

    ## Rules
    - Work only from `tasks/<id>/prompt.md` and the fixture source. Do not open `tasks/*/hidden_tests` or `tasks/*/reference.patch`.
    - Grading fails the attempt when `mix compile --warnings-as-errors`, the visible tests, `mix format --check-formatted`, or `mix credo --strict` fail. A failed compile or visible-test gate scores 0.
    - Stay inside the task's allowed paths.
    - Harnesses that are ready: #{ready_harnesses() |> Enum.join(", ")}.
    - Harnesses that are stubs and will not run: #{stub_harnesses() |> Enum.join(", ")}.

    ## Tasks
    #{task_section(tasks)}

    ## Run this
    #{primary_run(mode, harness, model, tasks, url)}

    ## The other way to run
    #{secondary_run(mode, harness, model, tasks, url)}

    The worker token is a placeholder. Ask the operator for `BENCH_WORKER_TOKEN`. Never guess it, and never commit it.

    ## Report
    Tell the operator the run id, the composite for each task, and the dashboard URLs:

    - Leaderboard: #{url}/
    - Tasks: #{url}/tasks
    - Runs: #{url}/runs

    Export the run with `mix bench.export` when they want a JSONL file.
    """
  end

  @doc "Mix task names mentioned in `text`, such as `bench.verify`."
  def mix_commands(text) do
    Regex.scan(~r/(?<![\w.])mix\s+([a-z][a-z0-9_.]*)/, text)
    |> Enum.map(fn [_, name] -> name end)
    |> Enum.uniq()
  end

  @doc "Public coordinator URL. Prefers PHX_HOST, then the endpoint host."
  def coordinator_url do
    case System.get_env("PHX_HOST") do
      host when is_binary(host) and host != "" ->
        scheme = System.get_env("PHX_SCHEME") || "https"
        "#{scheme}://#{host}"

      _ ->
        url = :bench_web |> Application.get_env(BenchWeb.Endpoint, []) |> Keyword.get(:url, [])
        host = url[:host]
        scheme = url[:scheme] || "https"

        if is_binary(host) and host not in ["localhost", "127.0.0.1"] do
          "#{scheme}://#{host}"
        else
          "https://bench.foresightcode.com"
        end
    end
  end

  @doc "Sorted harness names from the registry."
  def harnesses, do: BenchHarness.names() |> Enum.sort()

  @doc "Task ids on disk, sorted."
  def task_ids, do: Loader.all() |> Enum.map(& &1.id)

  defp toolchain do
    path = Path.join(Paths.root(), ".tool-versions")

    if File.regular?(path) do
      path |> File.read!() |> String.trim()
    else
      "elixir 1.20.5-otp-29\nerlang 29.1.3"
    end
  end

  defp ready_harnesses, do: Enum.reject(harnesses(), &MapSet.member?(@stubs, &1))
  defp stub_harnesses, do: Enum.filter(harnesses(), &MapSet.member?(@stubs, &1))

  defp task_section([]) do
    ids = task_ids() |> Enum.join("\n")

    """
    Omit `--tasks` to run every task. The ids are:

    #{ids}
    """
  end

  defp task_section(tasks) do
    "Run these task ids: #{Enum.join(tasks, ", ")}."
  end

  defp primary_run("remote", harness, model, tasks, url) do
    remote_block(harness, model, tasks, url)
  end

  defp primary_run(_mode, harness, model, tasks, _url) do
    local_block(harness, model, tasks)
  end

  defp secondary_run("remote", harness, model, tasks, _url) do
    local_block(harness, model, tasks)
  end

  defp secondary_run(_mode, harness, model, tasks, url) do
    remote_block(harness, model, tasks, url)
  end

  defp local_block(harness, model, tasks) do
    """
    On this machine, against a local Postgres:

    mix bench.run --executor local --harness #{harness} --model #{model}#{task_flag(tasks)}
    """
  end

  defp remote_block(harness, model, tasks, url) do
    """
    Queue work for the coordinator at #{url}, then pull it from the GPU host. Use the placeholder token:

    mix bench.run --executor remote --harness #{harness} --model #{model}#{task_flag(tasks)}

    On the GPU host, with the same checkout, Elixir, Postgres reachability, and runner image:

    BENCH_COORDINATOR_URL=#{url} BENCH_WORKER_TOKEN=#{@token_placeholder} mix bench.worker

    Point `BENCH_OPENAI_BASE_URL` at the Ollama or llama.cpp already running on that host when the harness is `openai_compatible` or `opencode`.
    """
  end

  defp task_flag([]), do: ""
  defp task_flag(tasks), do: " --tasks #{Enum.join(tasks, ",")}"

  defp normalize_mode(mode) when mode in [:local, "local"], do: "local"
  defp normalize_mode(mode) when mode in [:remote, "remote"], do: "remote"
  defp normalize_mode(_mode), do: "local"
end
