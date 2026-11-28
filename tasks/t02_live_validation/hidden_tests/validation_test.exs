defmodule PantryWeb.Hidden.ValidationTest do
  use PantryWeb.ConnCase, async: true

  setup :register_and_log_in_user

  test "phx-change shows the letter error and does not insert", %{conn: conn, user: user} do
    {:ok, view, _html} = live(conn, ~p"/recipes/new")

    html =
      view
      |> form("#recipe-form",
        recipe: %{title: "Soup", servings: 2, description: "12345"}
      )
      |> render_change()

    assert html =~ "must include a letter"
    scope = Pantry.Accounts.Scope.for_user(user)
    assert Pantry.Recipes.list_recipes(scope) == []
  end
end
