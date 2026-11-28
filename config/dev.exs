import Config

config :bench_web, BenchWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4000],
  check_origin: false,
  code_reloader: true,
  debug_errors: true,
  secret_key_base: "dev-secret-key-base-beam-bench-0123456789abcdef0123456789abcdef0",
  watchers: [
    esbuild: {Esbuild, :install_and_run, [:bench_web, ~w(--sourcemap=inline --watch)]},
    tailwind: {Tailwind, :install_and_run, [:bench_web, ~w(--watch)]}
  ]

config :bench_web, dev_routes: true

config :logger, :default_formatter, format: "[$level] $message\n"

config :phoenix, :stacktrace_depth, 20
config :phoenix, :plug_init_mode, :runtime
