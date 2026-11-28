# Coordinator and dashboard image for Coolify.
# Attempt isolation uses docker/runner/Dockerfile, built on the GPU host.
#
# Elixir 1.20.1 / OTP 28.4 on Debian bookworm, matching the bookworm-slim
# runtime below. OTP 27 cannot compile Elixir 1.20 coverage, and a floating
# tag can move onto a newer glibc than this runtime.

FROM hexpm/elixir:1.20.1-erlang-28.4.3-debian-bookworm-20260610 AS build

RUN apt-get update \
  && apt-get install -y --no-install-recommends build-essential git ca-certificates \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /app

RUN mix local.hex --force && mix local.rebar --force

ENV MIX_ENV=prod

COPY mix.exs mix.lock ./
COPY config config
COPY apps apps

RUN mix deps.get --only prod \
  && mix deps.compile \
  && cd apps/bench_web \
  && mix assets.deploy \
  && cd /app \
  && mix release

FROM debian:bookworm-slim AS runtime

RUN apt-get update \
  && apt-get install -y --no-install-recommends \
    ca-certificates \
    libncurses6 \
    libstdc++6 \
    locales \
    openssl \
    passwd \
  && sed -i '/en_US.UTF-8/s/^# //g' /etc/locale.gen \
  && locale-gen \
  && rm -rf /var/lib/apt/lists/*

ENV LANG=en_US.UTF-8 \
    LANGUAGE=en_US:en \
    LC_ALL=en_US.UTF-8 \
    MIX_ENV=prod \
    BENCH_REPO_ROOT=/app \
    PHX_SERVER=true \
    PORT=4000

WORKDIR /app

COPY --from=build /app/_build/prod/rel/beam_bench ./
COPY tasks /app/tasks
COPY fixtures /app/fixtures
COPY rel/entrypoint.sh /app/entrypoint.sh

RUN chmod 755 /app/entrypoint.sh \
  && useradd --create-home --uid 1000 bench \
  && chown -R bench:bench /app

USER bench

EXPOSE 4000

ENTRYPOINT ["/app/entrypoint.sh"]
