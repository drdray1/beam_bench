import Config

config :bench_core,
  ecto_repos: [BenchCore.Repo],
  generators: [timestamp_type: :utc_datetime],
  repo_root: Path.expand("..", __DIR__),
  worker_token: "dev-worker-token"

config :bench_core, Oban,
  repo: BenchCore.Repo,
  queues: [attempts: 1],
  plugins: [{Oban.Plugins.Pruner, max_age: 60 * 60 * 24 * 7}]

config :bench_core, BenchCore.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "beam_bench_dev",
  stacktrace: true,
  show_sensitive_data_on_connection_error: true,
  pool_size: 10

config :bench_web, BenchWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [formats: [html: BenchWeb.ErrorHTML, json: BenchWeb.ErrorJSON], layout: false],
  pubsub_server: BenchCore.PubSub,
  live_view: [signing_salt: "mPuq77gE"]

config :esbuild,
  version: "0.25.4",
  bench_web: [
    args:
      ~w(js/app.js --bundle --target=es2022 --outdir=../priv/static/assets/js --external:/fonts/* --external:/images/*),
    cd: Path.expand("../apps/bench_web/assets", __DIR__),
    env: %{"NODE_PATH" => [Path.expand("../deps", __DIR__), Mix.Project.build_path()]}
  ]

config :tailwind,
  version: "4.3.3",
  bench_web: [
    args: ~w(--input=assets/css/app.css --output=priv/static/assets/css/app.css),
    cd: Path.expand("../apps/bench_web", __DIR__),
    env: %{"NODE_PATH" => [Path.expand("../deps", __DIR__), Mix.Project.build_path()]}
  ]

config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

config :phoenix, :json_library, Jason

import_config "#{config_env()}.exs"
