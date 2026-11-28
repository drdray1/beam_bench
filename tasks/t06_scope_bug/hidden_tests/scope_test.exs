defmodule PantryWeb.Hidden.ScopeTest do
  use PantryWeb.ConnCase, async: true

  setup :register_and_log_in_user

  test "the index shows the scoped email", %{conn: conn, user: user} do
    {:ok, _view, html} = live(conn, ~p"/recipes")
    assert html =~ user.email
  end
end
