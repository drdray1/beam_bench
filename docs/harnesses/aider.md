# Aider

Status: stub. Not implemented.

`BenchHarness.Adapters.Aider` does not invoke Aider. `prepare/1` and `run/1` return `{:error, :not_configured}`. `mix bench.run --harness aider` records a failed attempt and does not edit the fixture.

A future adapter can call Aider non-interactively with `--message` and `--yes` inside the fixture workdir, map its edit log into the normalized trace, and record token usage from its summary when it prints one. The Docker runner image does not install Aider.
