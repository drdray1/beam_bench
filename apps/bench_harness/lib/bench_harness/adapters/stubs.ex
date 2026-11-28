defmodule BenchHarness.Adapters.NotConfigured do
  @moduledoc false

  def run(name, doc) do
    {:error, {:not_configured, name, doc}}
  end
end

defmodule BenchHarness.Adapters.CursorCLI do
  @moduledoc """
  Stub. This adapter does not run the Cursor CLI.

  `prepare/1` and `run/1` return `{:error, :not_configured}`. See
  `docs/harnesses/cursor.md` for the intended `agent` invocation.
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
  Stub. This adapter does not run Aider.

  `prepare/1` and `run/1` return `{:error, :not_configured}`. See
  `docs/harnesses/aider.md`.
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

defmodule BenchHarness.Adapters.CodexCLI do
  @moduledoc """
  Stub. This adapter does not run the Codex CLI.

  `prepare/1` and `run/1` return `{:error, :not_configured}`. See
  `docs/harnesses/codex.md`.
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
