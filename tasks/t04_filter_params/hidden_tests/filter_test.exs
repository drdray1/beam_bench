defmodule PantryWeb.Hidden.FilterTest do
  use PantryWeb.ConnCase, async: true

  setup :register_and_log_in_user

  test "q filters titles and the form patches the URL", %{conn: conn, user: user} do
    Pantry.RecipesFixtures.recipe_fixture(user, %{title: "Tomato soup"})
    Pantry.RecipesFixtures.recipe_fixture(user, %{title: "Pancakes"})

    {:ok, view, _html} = live(conn, ~p"/recipes?q=soup")
    assert has_element?(view, "#recipes", "Tomato soup")
    refute has_element?(view, "#recipes", "Pancakes")

    view |> form("#filter-form", %{q: "pan"}) |> render_change()
    assert_patch(view, ~p"/recipes?q=pan")
    assert has_element?(view, "#recipes", "Pancakes")
    refute has_element?(view, "#recipes", "Tomato soup")
  end
end
