# Codex CLI

Status: stub. Not implemented.

`BenchHarness.Adapters.CodexCLI` does not invoke the Codex CLI. `prepare/1` and `run/1` return `{:error, :not_configured}`. `mix bench.run --harness codex_cli` records a failed attempt and does not edit the fixture.

A future adapter should run the CLI in the fixture workdir with the task prompt, keep the model axis on the run record, and return the shared `%{trace, usage, turns, tool_calls}` map. The Docker runner image does not install the Codex CLI.
