defmodule BenchWeb.HealthController do
  @moduledoc """
  Unauthenticated liveness check for Coolify and Traefik.
  """

  use BenchWeb, :controller

  def show(conn, _params) do
    json(conn, %{status: "ok"})
  end
end
