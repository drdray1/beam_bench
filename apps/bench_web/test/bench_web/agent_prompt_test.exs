defmodule BenchWeb.AgentPromptTest do
  use ExUnit.Case, async: true

  alias BenchWeb.AgentPrompt

  test "every mix command in the prompt is a real task" do
    prompt = AgentPrompt.build()
    commands = AgentPrompt.mix_commands(prompt)
    assert "bench.verify" in commands
    assert "bench.run" in commands
    assert "bench.worker" in commands

    for name <- commands do
      assert task?(name), "missing mix task #{name}"
    end
  end

  # Credo is an umbrella dependency. A child app's test run does not load it
  # until its ebin is on the path. `mix credo` is still the root command.
  defp task?("credo") do
    ebin = Path.expand("../../../../_build/test/lib/credo/ebin", __DIR__)
    Code.prepend_path(ebin)
    match?({:module, _}, Code.ensure_loaded(Mix.Tasks.Credo))
  end

  defp task?(name), do: Mix.Task.get(name) != nil

  test "names the public coordinator and a token placeholder" do
    prompt =
      AgentPrompt.build(
        harness: "opencode",
        model: "local/qwen",
        mode: :remote,
        coordinator_url: "https://bench.example.test"
      )

    assert prompt =~ "https://github.com/drdray1/beam_bench"
    assert prompt =~ "https://bench.example.test"
    assert prompt =~ "BENCH_WORKER_TOKEN=replace-me"
    assert prompt =~ "--harness opencode"
    assert prompt =~ "--model local/qwen"
    assert prompt =~ "--executor remote"
    refute prompt =~ "dev-worker-token"
    assert prompt =~ "elixir 1.20.5-otp-29"
    assert prompt =~ "erlang 29.1.3"
    assert prompt =~ "hidden_tests"
    assert prompt =~ "mix compile --warnings-as-errors"
    assert prompt =~ "mix format --check-formatted"
    assert prompt =~ "mix credo --strict"
  end

  test "harness lists match the registry" do
    assert Enum.sort(AgentPrompt.harnesses()) == Enum.sort(BenchHarness.names())
  end

  test "a task subset is passed as --tasks" do
    prompt = AgentPrompt.build(tasks: ["t01_add_cuisine"])
    assert prompt =~ "--tasks t01_add_cuisine"
    assert prompt =~ "t01_add_cuisine"
  end
end
