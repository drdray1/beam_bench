defmodule PantryWeb.PageControllerTest do
  use PantryWeb.ConnCase

  test "GET /", %{conn: conn} do
    conn = get(conn, ~p"/")
    assert html_response(conn, 200) =~ "Recipes, ingredients, and kitchen jobs."
  end
end
