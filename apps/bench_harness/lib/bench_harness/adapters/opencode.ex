defmodule BenchHarness.Adapters.OpenCode do
  @moduledoc """
  [OpenCode](https://opencode.ai) headless mode (`opencode run`).

  The CLI is `BENCH_OPENCODE_BIN` or `opencode` on `PATH`. A run is
  non-interactive:

      opencode run --format json --auto --archived --standalone --model provider/model

  `--format json` prints one JSON object per line. This adapter normalizes
  those lines into the shared trace and sums tokens, cost, turns, and tool
  calls from `step_finish` and `tool_use` events.

  `--model` is OpenCode's `provider/model` selector. Examples:

    * `anthropic/claude-sonnet-4-5`
    * `openrouter/qwen/qwen-2.5-coder-32b`
    * `local/qwen2.5-coder-7b` with `BENCH_OPENCODE_BASE_URL` set to a
      llama.cpp, Ollama, or vLLM OpenAI-compatible `/v1` URL

  When that base URL is set for a non-hosted provider, the adapter passes
  `OPENCODE_CONFIG_CONTENT` so the private server (`--standalone`) sees the
  endpoint. Hosted providers (`anthropic`, `openai`, `openrouter`, and the
  other catalog ids) keep OpenCode's own credentials from the environment.

  `model: "mock"` replays `priv/recordings/opencode_run.jsonl` and does not
  start the CLI, so CI needs no API key.
  """

  @behaviour BenchHarness.Adapter

  @hosted ~w(
    anthropic
    openai
    openrouter
    google
    gemini
    groq
    mistral
    xai
    cohere
    azure
  )

  @impl true
  def prepare(context), do: prepare_with(bin(), context)

  @doc false
  def prepare_with(nil, context) do
    if mock?(context), do: :ok, else: {:error, :cli_not_found}
  end

  def prepare_with(_command, _context), do: :ok

  @impl true
  def run(context) do
    if mock?(context) do
      replay(context)
    else
      run_cli(context)
    end
  end

  @impl true
  def collect(_context), do: :ok

  @doc false
  def command_args(context) do
    [
      "run",
      "--format",
      "json",
      "--auto",
      "--archived",
      "--standalone",
      "--model",
      model_selector(context),
      context.prompt
    ]
  end

  @doc false
  def model_selector(%{model: model} = context) when is_binary(model) do
    cond do
      String.contains?(model, "/") -> model
      base_url(context) -> "local/" <> model
      true -> model
    end
  end

  @doc false
  def config_document(base_url, selector) when is_binary(base_url) and is_binary(selector) do
    {provider, model_id} = split_selector(selector)

    %{
      "$schema" => "https://opencode.ai/config.json",
      "model" => selector,
      "providers" => %{
        provider => %{
          "name" => provider,
          "package" => "@opencode/ai/providers/openai-compatible",
          "settings" => settings(base_url),
          "models" => %{
            model_id => %{
              "modelID" => model_id,
              "capabilities" => %{"tools" => true, "input" => ["text"], "output" => ["text"]}
            }
          }
        }
      }
    }
  end

  @doc false
  def parse_stream(output) when is_binary(output) do
    output
    |> String.split("\n", trim: true)
    |> Enum.flat_map(&decode_line/1)
  end

  @doc false
  def summarize(trace) when is_list(trace) do
    usage =
      trace
      |> Enum.filter(&(&1["kind"] == "step_finish"))
      |> Enum.reduce(empty_usage(), &add_finish/2)

    %{
      trace: trace,
      usage: usage,
      turns: usage.turns,
      tool_calls: Enum.count(trace, &(&1["kind"] == "tool_call"))
    }
  end

  @doc false
  def to_jsonl(trace) when is_list(trace) do
    Enum.map_join(trace, "\n", &Jason.encode!/1)
  end

  defp replay(context) do
    output = context |> recording_path() |> File.read!()
    {:ok, summarize(parse_stream(output))}
  end

  defp run_cli(context) do
    case bin() do
      nil ->
        {:error, :cli_not_found}

      command ->
        exec(command, context)
    end
  end

  defp exec(command, context) do
    timeout_ms = (context[:timeout_seconds] || 900) * 1_000
    opts = [cd: context.workdir, stderr_to_stdout: true] ++ env_opts(context)

    case timed_cmd(command, command_args(context), opts, timeout_ms) do
      {:timeout, output} ->
        {:error, {:opencode_timeout, output}}

      {output, 0} ->
        {:ok, summarize(parse_stream(output))}

      {output, status} ->
        {:error, {:opencode_exit, status, output}}
    end
  end

  defp timed_cmd(command, args, opts, timeout_ms) do
    task = Task.async(fn -> System.cmd(command, args, opts) end)

    case Task.yield(task, timeout_ms) do
      {:ok, result} ->
        result

      nil ->
        Task.shutdown(task, :brutal_kill)
        {:timeout, ""}
    end
  end

  defp env_opts(context) do
    case inline_config(context) do
      nil ->
        []

      config ->
        env =
          System.get_env()
          |> Map.put("OPENCODE_CONFIG_CONTENT", config)
          |> Enum.to_list()

        [env: env]
    end
  end

  defp inline_config(context) do
    selector = model_selector(context)

    case base_url(context) do
      url when is_binary(url) ->
        if inject_provider?(selector) do
          url |> config_document(selector) |> Jason.encode!()
        end

      _ ->
        nil
    end
  end

  defp inject_provider?(selector) do
    {provider, _model} = split_selector(selector)
    provider not in @hosted
  end

  defp base_url(context) do
    System.get_env("BENCH_OPENCODE_BASE_URL") || local_endpoint(context)
  end

  defp local_endpoint(%{endpoint: endpoint, model: model}) when is_binary(endpoint) do
    if bare_or_local?(model), do: endpoint
  end

  defp local_endpoint(_context), do: nil

  defp bare_or_local?(model) do
    not String.contains?(model, "/") or String.starts_with?(model, "local/")
  end

  defp settings(base_url) do
    settings = %{"baseURL" => base_url}

    case System.get_env("BENCH_OPENAI_API_KEY") do
      key when is_binary(key) and key != "" ->
        Map.put(settings, "apiKey", "{env:BENCH_OPENAI_API_KEY}")

      _ ->
        settings
    end
  end

  defp split_selector(selector) do
    case String.split(selector, "/", parts: 2) do
      [provider, model] -> {provider, model}
      [model] -> {"local", model}
    end
  end

  defp decode_line(line) do
    case Jason.decode(line) do
      {:ok, event} when is_map(event) -> [normalize(event)]
      _ -> []
    end
  end

  defp normalize(%{"type" => "text"} = event) do
    %{
      "kind" => "message",
      "role" => "assistant",
      "content" => get_in(event, ["part", "text"]) || "",
      "payload" => event
    }
  end

  defp normalize(%{"type" => "tool_use"} = event) do
    part = Map.get(event, "part", %{})
    state = Map.get(part, "state", %{})

    %{
      "kind" => "tool_call",
      "name" => part["tool"],
      "arguments" => state["input"] || %{},
      "output" => state["output"],
      "payload" => event
    }
  end

  defp normalize(%{"type" => type} = event) do
    %{"kind" => type, "payload" => event}
  end

  defp normalize(_event), do: %{"kind" => "unknown", "payload" => %{}}

  defp add_finish(event, usage) do
    part = get_in(event, ["payload", "part"]) || %{}
    tokens = part["tokens"] || %{}
    cache = tokens["cache"] || %{}

    %{
      usage
      | input_tokens: usage.input_tokens + number(tokens["input"]),
        output_tokens: usage.output_tokens + number(tokens["output"]),
        reasoning_tokens: usage.reasoning_tokens + number(tokens["reasoning"]),
        cache_read_tokens: usage.cache_read_tokens + number(cache["read"]),
        cache_write_tokens: usage.cache_write_tokens + number(cache["write"]),
        cost_usd: usage.cost_usd + number(part["cost"]),
        turns: usage.turns + 1
    }
  end

  defp empty_usage do
    %{
      input_tokens: 0,
      output_tokens: 0,
      reasoning_tokens: 0,
      cache_read_tokens: 0,
      cache_write_tokens: 0,
      cost_usd: 0.0,
      turns: 0
    }
  end

  defp number(nil), do: 0
  defp number(value) when is_integer(value), do: value
  defp number(value) when is_float(value), do: value

  defp recording_path(context) do
    context[:recording] ||
      System.get_env("BENCH_OPENCODE_RECORDING") ||
      Path.join(:code.priv_dir(:bench_harness), "recordings/opencode_run.jsonl")
  end

  defp mock?(context), do: context[:model] == "mock"

  defp bin do
    System.get_env("BENCH_OPENCODE_BIN") || System.find_executable("opencode")
  end
end
