defmodule BenchWeb.HealthControllerTest do
  use BenchWeb.ConnCase, async: true

  test "GET /health does not require a worker token", %{conn: conn} do
    conn = get(conn, ~p"/health")
    assert json_response(conn, 200) == %{"status" => "ok"}
  end
end
