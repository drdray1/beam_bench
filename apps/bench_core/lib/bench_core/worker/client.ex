defmodule BenchCore.Worker.Client do
  @moduledoc """
  HTTP client a remote worker uses to claim attempts and post results.

  The coordinator URL is `BENCH_COORDINATOR_URL` and the shared bearer
  token is `BENCH_WORKER_TOKEN`.
  """

  def register(url, token, name, hardware) do
    post(url, token, "/api/workers/register", %{name: name, hardware: hardware})
  end

  def claim(url, token) do
    post(url, token, "/api/attempts/claim", %{})
  end

  def complete(url, token, attempt_id, payload) do
    post(url, token, "/api/attempts/#{attempt_id}/complete", payload)
  end

  def heartbeat(url, token, name) do
    post(url, token, "/api/workers/heartbeat", %{name: name})
  end

  defp post(url, token, path, body) do
    Req.post(String.trim_trailing(url, "/") <> path,
      json: body,
      headers: [{"authorization", "Bearer " <> token}],
      receive_timeout: 30_000
    )
  end
end
