# Coordinator and dashboard image for Coolify.
# Attempt isolation uses docker/runner/Dockerfile, built on the GPU host.
#
# Keep in sync with .tool-versions and CI.

ARG ELIXIR_VERSION=1.20.5
ARG OTP_VERSION=29.1.3
ARG DEBIAN_VERSION=bookworm-20261123-slim
ARG BUILDER_IMAGE="hexpm/elixir:${ELIXIR_VERSION}-erlang-${OTP_VERSION}-debian-${DEBIAN_VERSION}"
ARG RUNNER_IMAGE="debian:${DEBIAN_VERSION}"

FROM ${BUILDER_IMAGE} AS builder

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

FROM ${RUNNER_IMAGE}

RUN apt-get update \
  && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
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

COPY --from=builder /app/_build/prod/rel/beam_bench ./
COPY tasks /app/tasks
COPY fixtures /app/fixtures
COPY .tool-versions /app/.tool-versions
COPY rel/entrypoint.sh /app/entrypoint.sh

RUN chmod 755 /app/entrypoint.sh \
  && useradd --create-home --uid 1000 bench \
  && chown -R bench:bench /app

USER bench

EXPOSE 4000

ENTRYPOINT ["/app/entrypoint.sh"]
