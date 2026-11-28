defmodule PantryWeb.PageController do
  use PantryWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
