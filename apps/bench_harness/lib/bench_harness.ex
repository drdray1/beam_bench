defmodule BenchHarness do
  @moduledoc """
  Harness adapters. Model and harness are separate axes: the same model
  can run under Claude Code, an OpenAI-compatible server, or the built-in loop.
  """

  alias BenchHarness.Adapters.Aider
  alias BenchHarness.Adapters.ClaudeCode
  alias BenchHarness.Adapters.CodexCLI
  alias BenchHarness.Adapters.CursorCLI
  alias BenchHarness.Adapters.MinimalLoop
  alias BenchHarness.Adapters.OpenAICompatible
  alias BenchHarness.Adapters.OpenCode

  @adapters %{
    "minimal_loop" => MinimalLoop,
    "openai_compatible" => OpenAICompatible,
    "claude_code" => ClaudeCode,
    "cursor_cli" => CursorCLI,
    "aider" => Aider,
    "opencode" => OpenCode,
    "codex_cli" => CodexCLI
  }

  @doc "Known harness names."
  def names, do: Map.keys(@adapters)

  @doc "Returns the adapter module or raises."
  def adapter!(name) do
    Map.fetch!(@adapters, name)
  end
end
