defmodule PantryWeb.StudioLiveTest do
  use PantryWeb.ConnCase, async: true

  setup :register_and_log_in_user

  test "adds an ingredient, a step, and a comment", %{conn: conn, user: user} do
    recipe = Pantry.RecipesFixtures.recipe_fixture(user, %{title: "Chili"})
    {:ok, view, _html} = live(conn, ~p"/recipes/#{recipe.id}/studio")

    view
    |> form("#ingredient-form", ingredient: %{name: "Beans", amount: "2 cans"})
    |> render_submit()

    assert render(view) =~ "Beans"

    view |> form("#step-form", %{body: "Simmer for twenty minutes"}) |> render_submit()
    assert render(view) =~ "Simmer for twenty minutes"

    view |> form("#comment-form", %{body: "Needs more salt"}) |> render_submit()
    assert has_element?(view, "#comment-list", "Needs more salt")

    view |> element("#visibility-public") |> render_click()
    assert has_element?(view, "#visibility-value", "public")
  end
end
