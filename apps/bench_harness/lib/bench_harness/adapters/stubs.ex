defmodule BenchHarness.Adapters.NotConfigured do
  @moduledoc false

  def run(name, doc) do
    {:error, {:not_configured, name, doc}}
  end
end

defmodule BenchHarness.Adapters.CursorCLI do
  @moduledoc """
  Stub for the Cursor CLI.

  Add an adapter that shells out to `agent` or `cursor-agent` with a
  prompt file and parses its transcript into the normalized trace.
  See `docs/harnesses/cursor.md`.
  """

  alias BenchHarness.Adapters.NotConfigured

  @behaviour BenchHarness.Adapter

  @impl true
  def prepare(_context), do: {:error, :not_configured}

  @impl true
  def run(_context) do
    NotConfigured.run(
      "cursor_cli",
      "Wire the Cursor CLI in BenchHarness.Adapters.CursorCLI. See docs/harnesses/cursor.md."
    )
  end
end

defmodule BenchHarness.Adapters.Aider do
  @moduledoc """
  Stub for Aider. See `docs/harnesses/aider.md`.
  """

  alias BenchHarness.Adapters.NotConfigured

  @behaviour BenchHarness.Adapter

  @impl true
  def prepare(_context), do: {:error, :not_configured}

  @impl true
  def run(_context) do
    NotConfigured.run("aider", "See docs/harnesses/aider.md.")
  end
end

defmodule BenchHarness.Adapters.OpenCode do
  @moduledoc """
  Stub for OpenCode. See `docs/harnesses/opencode.md`.
  """

  alias BenchHarness.Adapters.NotConfigured

  @behaviour BenchHarness.Adapter

  @impl true
  def prepare(_context), do: {:error, :not_configured}

  @impl true
  def run(_context) do
    NotConfigured.run("opencode", "See docs/harnesses/opencode.md.")
  end
end

defmodule BenchHarness.Adapters.CodexCLI do
  @moduledoc """
  Stub for Codex CLI. See `docs/harnesses/codex.md`.
  """

  alias BenchHarness.Adapters.NotConfigured

  @behaviour BenchHarness.Adapter

  @impl true
  def prepare(_context), do: {:error, :not_configured}

  @impl true
  def run(_context) do
    NotConfigured.run("codex_cli", "See docs/harnesses/codex.md.")
  end
end
