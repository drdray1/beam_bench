FROM elixir:1.18.4

RUN apt-get update && apt-get install -y --no-install-recommends git build-essential ca-certificates \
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
