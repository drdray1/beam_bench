# beam_bench

Public benchmark for LLMs, agent harnesses, and the machines they run on.
Tasks are multi-file changes to real Phoenix LiveView apps, not snippets.
The model and the harness are separate axes.

## Layout

| Path | What it is |
| --- | --- |
| `apps/bench_core` | Task loader, sandbox, scoring, Oban, results schema, worker client |
| `apps/bench_harness` | Harness behaviour and adapters |
| `apps/bench_web` | LiveView dashboard |
| `fixtures/pantry` | Recipes: scopes, uploads, Oban |
| `fixtures/rooms` | Chat: PubSub, Presence, ETS |
| `fixtures/ledger` | Watchlist: market behaviour, Req, JS hooks |
| `tasks/<id>` | Prompt, hidden tests, checks, reference patch |

Fixtures are standalone Phoenix apps (poncho), not umbrella children. An
attempt only sees that app.

## Rules

- Elixir 1.20.5 / OTP 29.1.3, pinned in `.tool-versions` (CI reads that file).
  Keep the pin, Docker, and CI in sync.
- Postgres 16, user `postgres` / password `postgres`. `docker compose up -d`
  starts it if needed.
- Phoenix 1.8.17 / LiveView 1.2 is the fixture line. Do not downgrade LiveView.
- Hidden tests in `tasks/` must stay hidden from the attempt sandbox.

## Running it

```bash
mix setup          # deps, database, dashboard assets
(cd fixtures/pantry && mix deps.get && mix test)
(cd fixtures/rooms && mix deps.get && mix test)
(cd fixtures/ledger && mix deps.get && mix test)
mix ecto.setup
mix bench.seed
mix phx.server     # http://localhost:4000
mix precommit      # warnings as errors, format, credo, test
```
