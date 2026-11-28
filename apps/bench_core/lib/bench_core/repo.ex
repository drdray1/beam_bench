defmodule BenchCore.Repo do
  use Ecto.Repo,
    otp_app: :bench_core,
    adapter: Ecto.Adapters.Postgres
end
