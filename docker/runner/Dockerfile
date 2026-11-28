# Elixir 1.20.1 / OTP 28.4 on Debian bookworm.
FROM hexpm/elixir:1.20.1-erlang-28.4.3-debian-bookworm-20260610

# OpenCode is a real harness (`opencode run`). Cursor CLI, Aider, and Codex CLI
# are stubs and are not installed.
RUN apt-get update && apt-get install -y --no-install-recommends git build-essential ca-certificates curl \
  && curl -fsSL https://opencode.ai/v2/install | bash \
  && ln -sf /root/.opencode/bin/opencode /usr/local/bin/opencode \
  && rm -rf /var/lib/apt/lists/*

RUN mix local.hex --force && mix local.rebar --force

WORKDIR /opt/fixtures
COPY fixtures/pantry/mix.exs fixtures/pantry/mix.lock /opt/fixtures/pantry/
COPY fixtures/rooms/mix.exs fixtures/rooms/mix.lock /opt/fixtures/rooms/
COPY fixtures/ledger/mix.exs fixtures/ledger/mix.lock /opt/fixtures/ledger/

RUN cd /opt/fixtures/pantry && mix deps.get && mix deps.compile \
  && cd /opt/fixtures/rooms && mix deps.get && mix deps.compile \
  && cd /opt/fixtures/ledger && mix deps.get && mix deps.compile

WORKDIR /work
CMD ["mix", "test"]
