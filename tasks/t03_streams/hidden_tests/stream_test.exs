defmodule PantryWeb.Hidden.StreamTest do
  use PantryWeb.ConnCase, async: true

  setup :register_and_log_in_user

  test "the list is a stream", %{conn: conn, user: user} do
    recipe = Pantry.RecipesFixtures.recipe_fixture(user, %{title: "Pho"})
    {:ok, view, _html} = live(conn, ~p"/recipes")
    assert has_element?(view, "#recipes[phx-update=stream]")
    assert has_element?(view, "#recipes-#{recipe.id}", "Pho")
    view |> element("#delete-recipe-#{recipe.id}") |> render_click()
    refute has_element?(view, "#recipes-#{recipe.id}")
  end
end
