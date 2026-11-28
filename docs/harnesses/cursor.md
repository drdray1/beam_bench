# Cursor CLI

Status: stub. Not implemented.

`BenchHarness.Adapters.CursorCLI` does not invoke `agent` or `cursor-agent`. `prepare/1` and `run/1` return `{:error, :not_configured}`. `mix bench.run --harness cursor_cli` records a failed attempt and does not edit the fixture.

To implement it later:

1. Shell out to the Cursor agent CLI with the task prompt and `workdir` as the workspace.
2. Parse its transcript into the normalized trace (`kind` of `message` or `tool_call`).
3. Return `%{trace, usage, turns, tool_calls}` from `run/1`.

The model name stays on the run, not inside the adapter, so the same model can be compared across harnesses. The Docker runner image does not install this CLI.
