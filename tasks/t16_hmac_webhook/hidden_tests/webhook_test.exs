defmodule LedgerWeb.Hidden.WebhookTest do
  use LedgerWeb.ConnCase, async: true

  @secret "test-secret"

  test "accepts a fresh signature and rejects a replay", %{conn: conn} do
    body = ~s({"symbol":"AAPL"})
    ts = System.system_time(:second) |> Integer.to_string()
    sig = sign(ts, body)

    conn =
      conn
      |> put_req_header("content-type", "application/octet-stream")
      |> put_req_header("x-timestamp", ts)
      |> put_req_header("x-signature", sig)
      |> post(~p"/api/webhooks/broker", body)

    assert json_response(conn, 200)["ok"]

    old = (System.system_time(:second) - 600) |> Integer.to_string()
    stale =
      build_conn()
      |> put_req_header("content-type", "application/octet-stream")
      |> put_req_header("x-timestamp", old)
      |> put_req_header("x-signature", sign(old, body))
      |> post(~p"/api/webhooks/broker", body)

    assert json_response(stale, 401)
  end

  defp sign(ts, body) do
    :crypto.mac(:hmac, :sha256, @secret, ts <> "." <> body) |> Base.encode16(case: :lower)
  end
end
