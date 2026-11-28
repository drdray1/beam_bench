import Config

config :bench_core, BenchCore.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "beam_bench_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: 10

config :bench_core, Oban, testing: :manual

config :bench_web, BenchWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "test-secret-key-base-beam-bench-0123456789abcdef0123456789abcdef",
  server: false

config :logger, level: :warning
config :phoenix, :plug_init_mode, :runtime
