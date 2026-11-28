defmodule PantryWeb.Hidden.SplitTest do
  use PantryWeb.ConnCase, async: true

  setup :register_and_log_in_user

  test "the studio is split and still adds an ingredient", %{conn: conn, user: user} do
    source = File.read!("lib/pantry_web/live/recipe_live/studio.ex")
    assert length(String.split(source, "\n")) < 450
    assert Code.ensure_loaded?(PantryWeb.RecipeLive.StudioView)
    assert File.read!("lib/pantry_web/live/recipe_live/timer_component.ex") =~ "use PantryWeb, :live_component"

    recipe = Pantry.RecipesFixtures.recipe_fixture(user, %{title: "Chili"})
    {:ok, view, _html} = live(conn, ~p"/recipes/#{recipe.id}/studio")

    view
    |> form("#ingredient-form", ingredient: %{name: "Beans", amount: "2 cans"})
    |> render_submit()

    assert render(view) =~ "Beans"
  end
end
