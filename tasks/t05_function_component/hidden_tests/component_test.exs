defmodule PantryWeb.Hidden.ComponentTest do
  use PantryWeb.ConnCase, async: true

  setup :register_and_log_in_user

  test "the card component renders the title", %{conn: conn, user: user} do
    Pantry.RecipesFixtures.recipe_fixture(user, %{title: "Pho"})
    assert Code.ensure_loaded?(PantryWeb.RecipeComponents)
        assert function_exported?(PantryWeb.RecipeComponents, :recipe_card, 1)
    source = File.read!("lib/pantry_web/components/recipe_components.ex")
    assert source =~ "attr :recipe"
    assert source =~ "slot :actions"
    {:ok, _view, html} = live(conn, ~p"/recipes")
    assert html =~ "Pho"
  end
end
