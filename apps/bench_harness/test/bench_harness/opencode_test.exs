defmodule BenchHarness.OpenCodeTest do
  use ExUnit.Case, async: true

  alias BenchHarness.Adapters.OpenCode

  @recording Path.expand("../../priv/recordings/opencode_run.jsonl", __DIR__)

  test "prepare skips the CLI for a mock model" do
    assert :ok = OpenCode.prepare_with(nil, %{model: "mock"})
  end

  test "prepare reports a missing binary for a real model" do
    assert {:error, :cli_not_found} =
             OpenCode.prepare_with(nil, %{model: "anthropic/claude-sonnet-4-5"})
  end

  test "prepare accepts an explicit binary" do
    assert :ok = OpenCode.prepare_with("/usr/local/bin/opencode", %{model: "openai/gpt-4.1"})
  end

  test "command args select any provider/model in headless JSON mode" do
    args =
      OpenCode.command_args(%{
        model: "openrouter/qwen/qwen-2.5-coder-32b",
        prompt: "Add a cuisine field"
      })

    assert args == [
             "run",
             "--format",
             "json",
             "--auto",
             "--archived",
             "--standalone",
             "--model",
             "openrouter/qwen/qwen-2.5-coder-32b",
             "Add a cuisine field"
           ]
  end

  test "a bare model name uses the local provider when an endpoint is configured" do
    context = %{model: "qwen2.5-coder-7b", endpoint: "http://127.0.0.1:8080/v1"}
    assert OpenCode.model_selector(context) == "local/qwen2.5-coder-7b"

    document = OpenCode.config_document("http://127.0.0.1:8080/v1", "local/qwen2.5-coder-7b")
    assert document["model"] == "local/qwen2.5-coder-7b"

    assert get_in(document, ["providers", "local", "settings", "baseURL"]) ==
             "http://127.0.0.1:8080/v1"

    assert get_in(document, ["providers", "local", "package"]) ==
             "@opencode/ai/providers/openai-compatible"
  end

  test "hosted providers are not rewritten into the local config document" do
    selector = OpenCode.model_selector(%{model: "anthropic/claude-sonnet-4-5"})
    assert selector == "anthropic/claude-sonnet-4-5"
  end

  test "recorded JSONL becomes a normalized trace with tokens, cost, turns, and tool calls" do
    output = File.read!(@recording)
    result = OpenCode.summarize(OpenCode.parse_stream(output))

    assert result.turns == 2
    assert result.tool_calls == 2
    assert result.usage.input_tokens == 1_200
    assert result.usage.output_tokens == 340
    assert result.usage.reasoning_tokens == 20
    assert result.usage.cache_read_tokens == 50
    assert result.usage.cache_write_tokens == 10
    assert_in_delta result.usage.cost_usd, 0.0123, 0.000_01

    assert Enum.any?(result.trace, fn event ->
             event["kind"] == "message" and event["content"] =~ "required field"
           end)

    assert Enum.any?(result.trace, fn event ->
             event["kind"] == "tool_call" and event["name"] == "write" and
               event["arguments"]["filePath"] =~ "recipe.ex"
           end)

    jsonl = OpenCode.to_jsonl(result.trace)
    decoded = jsonl |> String.split("\n") |> Enum.map(&Jason.decode!/1)
    assert decoded == result.trace
  end

  test "run replays the recording for the mock model and does not need the CLI" do
    assert {:ok, result} =
             OpenCode.run(%{
               model: "mock",
               prompt: "ignored",
               workdir: ".",
               recording: @recording
             })

    assert result.tool_calls == 2
    assert result.usage.cost_usd > 0
  end

  test "collect is part of the shared contract" do
    assert :ok = OpenCode.collect(%{model: "mock"})
  end
end
