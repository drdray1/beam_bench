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

- Elixir 1.20.5 / OTP 29.1.3 (`.tool-versions`; CI reads that file)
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
docker build -t beam_bench_runner:1.20.5 -f docker/runner/Dockerfile .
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

## Deploy

The root `Dockerfile` builds the coordinator and dashboard for Coolify's Docker build pack. Traefik terminates TLS. The app listens on HTTP inside the container. Do not turn on `force_ssl` in Phoenix, or health checks from Traefik fail.

### Coolify

1. New resource, type Dockerfile. Point it at this repository. Build pack: Docker. Dockerfile path: `Dockerfile`.
2. Attach a Coolify Postgres database and set `DATABASE_URL` to the internal URL Coolify shows (`ecto://` or `postgres://` both work). The database must already exist. Migrations run when the container starts.
3. Set the public port to `4000` (or whatever `PORT` is). Health check path: `/health`.
4. Set the environment variables below. `PHX_HOST` is the public hostname only, such as `bench.example.com`, with no scheme.
5. In Cloudflare Access, bypass `/health` and `/api/*`. Access cookies block the Coolify health check and worker bearer tokens. The dashboard can stay behind Access.

The container entrypoint runs `BenchCore.Release.migrate/0` and then starts the release. Leave Coolify's start command empty so that entrypoint is used. A pre-deploy command, if you prefer migrations before the new container starts, is:

```bash
/app/bin/beam_bench eval "BenchCore.Release.migrate"
```

Roll back with `/app/bin/beam_bench eval "BenchCore.Release.rollback(20260102000000)"`. Do not run `mix bench.seed` in production. The release has no seed step. The image has no Mix.

### Environment

| Variable | Required | Purpose |
| --- | --- | --- |
| `DATABASE_URL` | yes | Postgres URL |
| `SECRET_KEY_BASE` | yes | `mix phx.gen.secret` |
| `BENCH_WORKER_TOKEN` | yes | Bearer token for `/api/*` |
| `PHX_HOST` | yes | Public hostname, used for `check_origin` |
| `PHX_SCHEME` | no | Defaults to `https` |
| `PORT` | no | Defaults to `4000` |
| `POOL_SIZE` | no | Defaults to `10` |
| `PHX_SERVER` | no | Set to `true` in the image so the endpoint listens. Leave it unset on a worker |
| `BENCH_REPO_ROOT` | no | Defaults to `/app`, where `tasks/` and `fixtures/` are copied |

`tasks/` and `fixtures/` ship in the image so the coordinator can read prompts and fixture source. Attempt execution on that container is not the GPU path. The image does not include fixture `deps/` or `_build/`.

### GPU host

Run the worker on the machine that has the GPU. Do not mount the Docker socket into the Coolify container.

The worker loads the attempt from Postgres (`Repo.get!`) and writes the score there. It also calls the coordinator over HTTPS to claim and complete. The GPU host needs a checkout of this repo, Elixir 1.20.5 / OTP 29.1.3, fixture deps, and a `DATABASE_URL` that reaches the same database. Publish that Postgres port only to the GPU host. Do not leave it open on the public internet.

`MIX_ENV=prod` makes `runtime.exs` read `DATABASE_URL`. Leave `PHX_SERVER` unset on the worker so it does not bind a port. Set `BENCH_REPO_ROOT` to the checkout. `SECRET_KEY_BASE` must be set because prod config requires it. It does not have to match the coordinator.

```bash
docker build -t beam_bench_runner:1.20.5 -f docker/runner/Dockerfile .
```

That image is the attempt sandbox (`beam_bench_runner:1.20.5`) for `--executor docker` on this host. `mix bench.worker` itself grades in a local sandbox and does not need the socket.

Point an existing Ollama (or llama.cpp, or vLLM) at the worker and start it:

```bash
MIX_ENV=prod \
DATABASE_URL='ecto://user:pass@coolify-db:5432/beam_bench' \
SECRET_KEY_BASE="$(mix phx.gen.secret)" \
BENCH_WORKER_TOKEN=the-same-token \
BENCH_REPO_ROOT="$PWD" \
PHX_HOST=bench.example.com \
BENCH_COORDINATOR_URL=https://bench.example.com \
BENCH_WORKER_NAME=rtx-3070 \
BENCH_GPU_MODEL="NVIDIA GeForce RTX 3070" \
BENCH_GPU_VRAM_MB=8192 \
BENCH_INFERENCE_SERVER=ollama \
BENCH_OPENAI_BASE_URL=http://127.0.0.1:11434/v1 \
mix bench.worker
```

Queue from that same checkout. The coordinator image cannot run Mix:

```bash
MIX_ENV=prod \
DATABASE_URL='ecto://user:pass@coolify-db:5432/beam_bench' \
SECRET_KEY_BASE="$(mix phx.gen.secret)" \
BENCH_WORKER_TOKEN=the-same-token \
BENCH_REPO_ROOT="$PWD" \
PHX_HOST=bench.example.com \
mix bench.run --executor remote --harness openai_compatible \
  --model qwen2.5-coder:7b --tasks t01_add_cuisine
```

`BENCH_OPENAI_BASE_URL` is read on the worker, where Ollama is already running. OpenCode on that same host uses `BENCH_OPENCODE_BASE_URL` the same way. `--model` stays `provider/model` for OpenCode, for example `local/qwen2.5-coder:7b`.

## Decisions that differ from the first sketch

- LiveView 1.2, because that is what `phx.new` 1.8.17 generates.
- HTTP workers instead of distributed Erlang.
- A local Mix executor beside Docker, so verification runs without nested Docker.
- Password hashing is HMAC-SHA256, not bcrypt, so fixtures do not need a NIF.
- Auth follows `phx.gen.auth` scopes (`Scope`, session token, `on_mount`) without the email-confirmation flow.
- Charts are SVG in LiveView, not a JavaScript chart library.
- Mutation grading is search-and-replace in `checks.yaml`, not a third-party mutator.
- Starting states are patches in the monorepo, not per-fixture git submodules.

Coding jobs can be handed off from Hermes to the OpenCode hub.

## Deployment

**Prod — Coolify:** `bench.foresightcode.com`. There is no Fly deployment —
Coolify is the only environment.
