defmodule PantryWeb.Hidden.CuisineLiveTest do
  use PantryWeb.ConnCase, async: true

  setup :register_and_log_in_user

  test "the show page renders cuisine", %{conn: conn, user: user} do
    scope = Pantry.Accounts.Scope.for_user(user)

    {:ok, recipe} =
      Pantry.Recipes.create_recipe(scope, %{
        title: "Soup",
        servings: 2,
        cuisine: "Thai"
      })

    {:ok, _view, html} = live(conn, ~p"/recipes/#{recipe.id}")
    assert html =~ "Thai"
  end
end
