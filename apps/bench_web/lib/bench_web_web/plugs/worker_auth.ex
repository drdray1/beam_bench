defmodule BenchWeb.Plugs.WorkerAuth do
  @moduledoc """
  Bearer token check for remote workers. The token is `BENCH_WORKER_TOKEN`
  in production and `:worker_token` in config otherwise.
  """

  import Plug.Conn

  def init(opts), do: opts

  def call(conn, _opts) do
    expected = Application.get_env(:bench_core, :worker_token)

    case get_req_header(conn, "authorization") do
      ["Bearer " <> ^expected] when is_binary(expected) and expected != "" ->
        conn

      _ ->
        conn
        |> put_resp_content_type("application/json")
        |> send_resp(401, ~s({"error":"unauthorized"}))
        |> halt()
    end
  end
end
