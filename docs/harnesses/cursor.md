# Cursor CLI

`BenchHarness.Adapters.CursorCLI` is a stub. To add it:

1. Shell out to the Cursor agent CLI (`agent` or `cursor-agent`) with the task prompt and `workdir` as the workspace.
2. Parse its transcript into the normalized trace (`kind` of `message` or `tool_call`).
3. Return `%{trace, usage, turns, tool_calls}` from `run/1`.

The model name stays on the run, not inside the adapter, so the same model can be compared across harnesses.
