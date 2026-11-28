defmodule BenchHarness.Adapters.OpenAICompatible do
  @moduledoc """
  Chat-completions tool loop for llama.cpp server, Ollama, vLLM, LM Studio,
  and OpenRouter.

  Set `endpoint` to the server origin (`http://127.0.0.1:8080`). The adapter
  posts to `/v1/chat/completions`. `BENCH_OPENAI_BASE_URL` and
  `BENCH_OPENAI_API_KEY` override the context.
  """

  alias BenchHarness.Adapters.MinimalLoop

  @behaviour BenchHarness.Adapter

  @impl true
  def prepare(context) do
    if endpoint(context) == nil do
      {:error, "set endpoint or BENCH_OPENAI_BASE_URL"}
    else
      :ok
    end
  end

  @impl true
  def run(context) do
    tools = Map.get(context, :tools, default_tools())
    messages = [%{"role" => "user", "content" => context.prompt}]
    loop(context, messages, tools, [], 0, 0, context[:timeout_seconds] || 8)
  end

  defp loop(_context, _messages, _tools, trace, turns, calls, 0) do
    {:ok, result(trace, turns, calls)}
  end

  defp loop(context, messages, tools, trace, turns, calls, left) do
    body = %{
      model: context.model,
      temperature: context[:temperature] || 0.0,
      messages: messages,
      tools: Enum.map(tools, &openai_tool/1)
    }

    case post(context, body) do
      {:ok, %{"choices" => [%{"message" => message} | _]}} ->
        tool_calls = message["tool_calls"] || []

        if tool_calls == [] do
          event = %{"kind" => "message", "role" => "assistant", "content" => message["content"]}
          {:ok, result([event | trace], turns + 1, calls)}
        else
          {messages, trace, calls} =
            apply_tools(context, messages, message, tool_calls, trace, calls)

          loop(context, messages, tools, trace, turns + 1, calls, left - 1)
        end

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp apply_tools(context, messages, message, tool_calls, trace, calls) do
    messages = messages ++ [message]

    {messages, trace, calls} =
      Enum.reduce(tool_calls, {messages, trace, calls}, fn call, {messages, trace, calls} ->
        name = get_in(call, ["function", "name"])
        args = decode_args(get_in(call, ["function", "arguments"]))
        output = MinimalLoop.exec_tool(context.workdir, name, args)

        event = %{
          "kind" => "tool_call",
          "name" => name,
          "arguments" => args,
          "output" => truncate(output)
        }

        tool_message = %{
          "role" => "tool",
          "tool_call_id" => call["id"],
          "content" => truncate(output)
        }

        {messages ++ [tool_message], [event | trace], calls + 1}
      end)

    {messages, trace, calls}
  end

  defp post(context, body) do
    url = endpoint(context) <> "/v1/chat/completions"
    headers = [{"content-type", "application/json"}]

    headers =
      if key = api_key(), do: [{"authorization", "Bearer " <> key} | headers], else: headers

    case Req.post(url, json: body, headers: headers, receive_timeout: 120_000) do
      {:ok, %{status: status, body: body}} when status in 200..299 -> {:ok, body}
      {:ok, %{status: status, body: body}} -> {:error, {:http, status, body}}
      {:error, reason} -> {:error, reason}
    end
  end

  defp result(trace, turns, calls) do
    %{
      trace: Enum.reverse(trace),
      usage: %{input_tokens: 0, output_tokens: 0, cost_usd: 0.0},
      turns: turns,
      tool_calls: calls
    }
  end

  defp openai_tool(tool) do
    %{
      "type" => "function",
      "function" => %{
        "name" => tool["name"],
        "parameters" => %{
          "type" => "object",
          "properties" =>
            Map.new(tool["parameters"], fn {key, type} ->
              {key, %{"type" => type}}
            end)
        }
      }
    }
  end

  defp default_tools do
    [
      %{"name" => "read_file", "parameters" => %{"path" => "string"}},
      %{"name" => "write_file", "parameters" => %{"path" => "string", "content" => "string"}},
      %{"name" => "list_files", "parameters" => %{"path" => "string"}},
      %{"name" => "run_mix", "parameters" => %{"args" => "array"}}
    ]
  end

  defp decode_args(args) when is_map(args), do: args
  defp decode_args(args) when is_binary(args), do: Jason.decode!(args)
  defp decode_args(_), do: %{}

  defp endpoint(context) do
    context[:endpoint] || System.get_env("BENCH_OPENAI_BASE_URL")
  end

  defp api_key, do: System.get_env("BENCH_OPENAI_API_KEY")

  defp truncate(text) when byte_size(text) > 8_000, do: binary_part(text, 0, 8_000)
  defp truncate(text), do: text
end
