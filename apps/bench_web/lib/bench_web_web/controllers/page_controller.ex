defmodule BenchWeb.PageController do
  use BenchWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
