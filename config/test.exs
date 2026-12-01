import Config

# Per-worktree isolation. Inside a git worktree (`.git` is a file, as in the
# OpenCode server's /workspace/worktrees/*), the test database partition and the
# test HTTP port default to values derived from the worktree name, so two suites
# can run at once without sharing the test DB or port 4002. An explicit
# MIX_TEST_PARTITION / TEST_HTTP_PORT always wins; a normal checkout and CI keep
# the original database name and 4002 unchanged.
worktree =
  1..4
  |> Enum.map(&Path.expand(String.duplicate("../", &1) <> ".git", __DIR__))
  |> Enum.find(&File.regular?/1)
  |> case do
    nil ->
      nil

    git_file ->
      git_file
      |> Path.dirname()
      |> Path.basename()
      |> String.downcase()
      |> String.replace(~r/[^a-z0-9_]/, "_")
  end

test_partition =
  System.get_env("MIX_TEST_PARTITION") || if(worktree, do: "_" <> worktree, else: "")

test_http_port =
  System.get_env("TEST_HTTP_PORT") ||
    if(worktree, do: Integer.to_string(4100 + :erlang.phash2(worktree, 800)), else: "4002")

config :bench_core, BenchCore.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "beam_bench_test#{test_partition}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: 10

config :bench_core, Oban, testing: :manual

config :bench_web, BenchWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: String.to_integer(test_http_port)],
  secret_key_base: "test-secret-key-base-beam-bench-0123456789abcdef0123456789abcdef",
  server: false

config :logger, level: :warning
config :phoenix, :plug_init_mode, :runtime
