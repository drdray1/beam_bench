defmodule BenchHarness.Adapters.ClaudeCode do
  @moduledoc """
  Claude Code headless mode.

  Invokes `claude -p` with `--output-format stream-json` and normalizes
  each JSON line into the shared trace. The binary is `BENCH_CLAUDE_BIN`
  or `claude` on `PATH`. This adapter does not vendor the CLI.
  """

  @behaviour BenchHarness.Adapter

  @impl true
  def prepare(_context) do
    if bin() == nil, do: {:error, :cli_not_found}, else: :ok
  end

  @impl true
  def collect(_context), do: :ok

  @impl true
  def run(context) do
    case bin() do
      nil ->
        {:error, :cli_not_found}

      command ->
        args = [
          "-p",
          context.prompt,
          "--output-format",
          "stream-json",
          "--dangerously-skip-permissions"
        ]

        {output, status} =
          System.cmd(command, args, cd: context.workdir, stderr_to_stdout: true)

        if status == 0 do
          {:ok, %{trace: parse_stream(output), usage: %{}, turns: 0, tool_calls: 0}}
        else
          {:error, {:claude_exit, status, output}}
        end
    end
  end

  defp bin do
    System.get_env("BENCH_CLAUDE_BIN") || System.find_executable("claude")
  end

  defp parse_stream(output) do
    output
    |> String.split("\n", trim: true)
    |> Enum.flat_map(&decode_line/1)
  end

  defp decode_line(line) do
    case Jason.decode(line) do
      {:ok, %{"type" => type} = event} ->
        [%{"kind" => type, "payload" => event}]

      _ ->
        []
    end
  end
end
