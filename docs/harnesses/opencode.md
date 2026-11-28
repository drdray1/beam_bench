# OpenCode

Status: implemented. `BenchHarness.Adapters.OpenCode` shells out to the OpenCode CLI (`opencode`, from [sst/opencode](https://github.com/sst/opencode) / the current `opencode` binary).

Headless invocation:

```bash
opencode run --format json --auto --archived --standalone \
  --model provider/model \
  "the task prompt"
```

`--format json` writes one JSON object per line (`step_start`, `text`, `tool_use`, `step_finish`, `error`, …). The adapter normalizes that stream into the shared trace and sums tokens, cost, turns, and tool calls from `step_finish` and `tool_use`.

`prepare/1` checks that the binary exists. `run/1` edits the fixture workdir and returns the trace. `collect/1` is the shared no-op callback; the normalized trace is already on the `run/1` result.

## Models

`--model` is OpenCode's `provider/model` selector. The provider is the segment before the first slash.

```bash
# Anthropic. ANTHROPIC_API_KEY must be in the environment.
mix bench.run --harness opencode --model anthropic/claude-sonnet-4-5 --tasks t01_add_cuisine

# OpenRouter.
mix bench.run --harness opencode --model openrouter/qwen/qwen-2.5-coder-32b --tasks t01_add_cuisine

# llama.cpp, Ollama, or vLLM (OpenAI-compatible /v1).
BENCH_OPENCODE_BASE_URL=http://127.0.0.1:8080/v1 \
BENCH_OPENAI_API_KEY=optional \
mix bench.run --harness opencode --model local/qwen2.5-coder-7b --tasks t01_add_cuisine
```

`BENCH_OPENCODE_BASE_URL` is written into `OPENCODE_CONFIG_CONTENT` as an `@opencode/ai/providers/openai-compatible` provider. Hosted catalog providers (`anthropic`, `openai`, `openrouter`, and the other built-in ids) are left on OpenCode's own credentials. A model name with no slash is treated as `local/<name>` when a base URL is set.

The binary is `opencode` on `PATH`, or `BENCH_OPENCODE_BIN`.

## CI

`mix bench.run --harness opencode --model mock` replays `apps/bench_harness/priv/recordings/opencode_run.jsonl`. Unit tests parse that file directly. Neither path calls the network or needs an API key.

Install the CLI in the runner image with the Dockerfile (`curl -fsSL https://opencode.ai/v2/install | bash`). Cursor CLI, Aider, and Codex CLI are stubs and are not installed there.
