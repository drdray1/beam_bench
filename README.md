# beam_bench

Public benchmark for LLMs, agent harnesses, and the machines they run on. Tasks are multi-file changes to real Phoenix LiveView apps, not snippets.

The model and the harness are separate axes. A Qwen checkpoint on an RTX 3070 through llama.cpp can be compared with Claude Sonnet through Claude Code on the same tasks, with the same hidden tests.

## Layout

| Path | What it is |
| --- | --- |
| `apps/bench_core` | Task loader, sandbox, scoring, Oban queue, results schema, worker client |
| `apps/bench_harness` | Harness behaviour and adapters |
| `apps/bench_web` | LiveView dashboard |
| `fixtures/pantry` | Recipes: scopes, uploads, Oban |
| `fixtures/rooms` | Chat: PubSub, Presence, ETS |
| `fixtures/ledger` | Watchlist: market behaviour, Req, JS hooks |
| `tasks/<id>` | Prompt, hidden tests, checks, reference patch |

Fixtures are standalone Phoenix apps (poncho), not umbrella children. An attempt only sees that app.

## Requirements

- Elixir 1.18 / OTP 27 (CI pins 1.18.4 / 27.3)
- Postgres 16, user `postgres`, password `postgres`
- The three fixture apps' dependencies (`mix deps.get` inside each)

Phoenix 1.8.17's installer pulls LiveView 1.2. That is the line these fixtures use. LiveView 1.1 is older and has published security advisories; the task surface (streams, `assign_async`, `start_async`, hooks, scopes) is the same.

## Setup

```bash
mix setup   # deps, database, dashboard assets when you serve the app
(cd fixtures/pantry && mix deps.get && mix test)
(cd fixtures/rooms && mix deps.get && mix test)
(cd fixtures/ledger && mix deps.get && mix test)
```

`docker compose up -d` starts Postgres if you do not already have it.

Create the bench database and seed the dashboard:

```bash
mix ecto.setup
mix bench.seed
mix phx.server
```

Open `http://localhost:4000` for the leaderboard, task heatmap, cost-versus-score chart, and tokens/sec bars. A run page updates over PubSub. An attempt page shows the diff and the normalized trace.

## Run locally

```bash
# Control harness, recorded model, no API key
mix bench.run --model mock --harness minimal_loop --tasks t01_add_cuisine

# OpenAI-compatible server (llama.cpp, Ollama, vLLM, LM Studio, OpenRouter)
BENCH_OPENAI_BASE_URL=http://127.0.0.1:8080 \
BENCH_OPENAI_API_KEY=optional \
mix bench.run --model qwen2.5-coder-7b --harness openai_compatible --tasks t01_add_cuisine

# Claude Code headless, if `claude` is on PATH
mix bench.run --model claude-sonnet --harness claude_code --tasks t01_add_cuisine

# OpenCode headless. Model is provider/model. Mock replays a recorded JSONL stream.
mix bench.run --harness opencode --model mock --tasks t01_add_cuisine
mix bench.run --harness opencode --model anthropic/claude-sonnet-4-5 --tasks t01_add_cuisine
BENCH_OPENCODE_BASE_URL=http://127.0.0.1:8080/v1 \
  mix bench.run --harness opencode --model local/qwen2.5-coder-7b --tasks t01_add_cuisine
```

`--executor docker` records that the attempt should run in the runner image. Build it with:

```bash
docker build -t beam_bench_runner:1.18 -f docker/runner/Dockerfile .
```

The image warms Hex deps for the three fixtures and installs the OpenCode CLI (`opencode`). Cursor CLI, Aider, and Codex CLI are stubs and are not installed. `BenchCore.Executors.Docker` runs with `--network none` unless you pass a Docker network that can see only the inference server. Grading in `mix bench.run` uses the local Mix sandbox so CI does not need Docker-in-Docker. Use the Docker executor when you want the network and image isolation on a worker. A containerized OpenCode run needs a network that can reach its model endpoint.

Export a run:

```bash
mix bench.export --run 1 --out run.jsonl
```

## Remote workers

The coordinator queues attempts with `--executor remote`. A worker on another machine (the 3070 box, for example) pulls them over HTTP.

On the coordinator:

```bash
BENCH_WORKER_TOKEN=replace-me mix phx.server
mix bench.run --model qwen2.5-coder-7b --harness openai_compatible --executor remote --tasks t01_add_cuisine
```

On the worker, with this repo checked out and Docker or local Elixir available:

```bash
BENCH_COORDINATOR_URL=http://coordinator:4000 \
BENCH_WORKER_TOKEN=replace-me \
BENCH_WORKER_NAME=rtx-3070 \
BENCH_GPU_MODEL="NVIDIA GeForce RTX 3070" \
BENCH_GPU_VRAM_MB=8192 \
BENCH_INFERENCE_SERVER=llama.cpp \
BENCH_QUANTIZATION=Q4_K_M \
mix bench.worker
```

`nvidia-smi` fills GPU name, VRAM, driver, and CUDA when it is installed. The `BENCH_*` variables cover machines where it is not on `PATH`, plus measured prompt/gen tokens per second and TTFT.

Distributed Erlang is not required. HTTP plus a bearer token works across NATs and is the v1 worker protocol (`POST /api/workers/register`, `POST /api/attempts/claim`, `POST /api/attempts/:id/complete`).

## Scoring

An attempt stores raw metrics and a composite.

Gates (composite is 0 if either fails):

- `mix compile --warnings-as-errors`
- existing visible tests still pass

Then:

- hidden-test pass rate
- quality multiplier in `[0.5, 1.0]`: format, credo regressions, files outside `allowed_paths`, and very large diffs
- efficiency: input/output tokens, cost, wall time, tokens/sec, turns, tool calls

`pass@k` is 1 when any of the `k` attempts for a task is a full pass. `--k` on `mix bench.run` sets it.

## Tasks

Each directory under `tasks/` has:

- `task.yaml` — fixture, tier, tags, timeout, allowed paths, optional `start_patch`
- `prompt.md` — the natural-language request only
- `hidden_tests/` — copied in only after the agent exits
- `checks.yaml` — extra commands, coverage, or mutations
- `reference.patch` — a known solution, applied on top of the start patch when there is one

```bash
mix bench.verify
mix bench.verify --tasks t01_add_cuisine
```

Verification fails unless the starting tree fails the hidden contract and the reference patch passes it, including visible tests, warnings-as-errors, and `mix format --check-formatted`.

Tiers:

1. Basic LiveView and Ecto (field, validation, streams, URL filters, components, scope bug, mutation-graded test)
2. Features (CRUD, uploads, PubSub, Oban, async, sortable hook, rate limit, HMAC, CSV)
3. OTP and systems (Presence, ETS cache, roles, tenant scope, Req client, infinite scroll)
4. Maintenance (warnings, PubSub race, splitting a large LiveView, coverage)

## Adding a task

1. Create `tasks/<id>/` with `task.yaml`, `prompt.md`, `hidden_tests/`, and `checks.yaml`.
2. Generate `reference.patch` from the fixture root (`git diff` against the base, or against the tree after `start.patch`).
3. `mix bench.verify --tasks <id>`.

Hidden tests should fail on the starting tree because behaviour is wrong, not because the test file itself is broken. The sandbox never shows the agent `tasks/` or the patch.

## Adding a harness

Implement `BenchHarness.Adapter`:

```elixir
@callback prepare(context) :: :ok | {:error, term()}
@callback run(context) :: {:ok, %{trace: list, usage: map, turns: non_neg_integer, tool_calls: non_neg_integer}} | {:error, term()}
```

Register the module in `BenchHarness.adapter!/1`.

| Harness | Status | How a run starts |
| --- | --- | --- |
| `minimal_loop` | implemented | Built-in read/write/list/`mix` loop. `--model mock` replays `priv/recordings/<task>.json`. |
| `openai_compatible` | implemented | Chat-completions tools against llama.cpp, Ollama, vLLM, LM Studio, or OpenRouter. |
| `claude_code` | implemented | `claude -p --output-format stream-json`. |
| `opencode` | implemented | `opencode run --format json --auto --archived --standalone --model provider/model`. `--model mock` replays `priv/recordings/opencode_run.jsonl`. See `docs/harnesses/opencode.md`. |
| `cursor_cli` | stub | Not implemented. `docs/harnesses/cursor.md`. |
| `aider` | stub | Not implemented. `docs/harnesses/aider.md`. |
| `codex_cli` | stub | Not implemented. `docs/harnesses/codex.md`. |

## Adding a model

Pass `--model` and, for an HTTP server, `BENCH_OPENAI_BASE_URL`. Record `seed` and `temperature` on the run. Hardware (GPU, quant, context length, measured tokens/sec, TTFT) is a column of its own, not part of the model name.

## Decisions that differ from the first sketch

- LiveView 1.2, because that is what `phx.new` 1.8.17 generates.
- HTTP workers instead of distributed Erlang.
- A local Mix executor beside Docker, so verification runs without nested Docker.
- Password hashing is HMAC-SHA256, not bcrypt, so fixtures do not need a NIF.
- Auth follows `phx.gen.auth` scopes (`Scope`, session token, `on_mount`) without the email-confirmation flow.
- Charts are SVG in LiveView, not a JavaScript chart library.
- Mutation grading is search-and-replace in `checks.yaml`, not a third-party mutator.
- Starting states are patches in the monorepo, not per-fixture git submodules.
