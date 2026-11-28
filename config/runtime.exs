import Config

if config_env() == :prod do
  database_url =
    System.get_env("DATABASE_URL") ||
      raise "DATABASE_URL is missing. Set it to the Coolify Postgres URL."

  pool_size = String.to_integer(System.get_env("POOL_SIZE") || "10")

  config :bench_core, BenchCore.Repo,
    url: database_url,
    pool_size: pool_size

  secret_key_base =
    System.get_env("SECRET_KEY_BASE") ||
      raise "SECRET_KEY_BASE is missing. Generate one with `mix phx.gen.secret`."

  worker_token =
    System.get_env("BENCH_WORKER_TOKEN") ||
      raise "BENCH_WORKER_TOKEN is missing. Workers send it as a bearer token."

  host = System.get_env("PHX_HOST") || "localhost"
  port = String.to_integer(System.get_env("PORT") || "4000")
  scheme = System.get_env("PHX_SCHEME") || "https"
  repo_root = System.get_env("BENCH_REPO_ROOT") || "/app"

  config :bench_core, :repo_root, repo_root
  config :bench_core, :worker_token, worker_token

  config :bench_web, BenchWeb.Endpoint,
    url: [host: host, port: 443, scheme: scheme],
    http: [ip: {0, 0, 0, 0}, port: port],
    secret_key_base: secret_key_base,
    check_origin: ["#{scheme}://#{host}"]

  # The image sets PHX_SERVER=true. A GPU host running `mix bench.worker`
  # with MIX_ENV=prod leaves this unset so it does not bind a port.
  if System.get_env("PHX_SERVER") == "true" do
    config :bench_web, BenchWeb.Endpoint, server: true
  end
end
