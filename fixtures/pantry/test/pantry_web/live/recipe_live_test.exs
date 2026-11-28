defmodule PantryWeb.RecipeLiveTest do
  use PantryWeb.ConnCase, async: true

  setup :register_and_log_in_user

  test "lists and deletes a recipe", %{conn: conn, user: user} do
    recipe = Pantry.RecipesFixtures.recipe_fixture(user, %{title: "Tomato soup"})
    {:ok, view, html} = live(conn, ~p"/recipes")

    assert html =~ "Tomato soup"
    assert html =~ user.email

    view |> element("#delete-recipe-#{recipe.id}") |> render_click()
    refute has_element?(view, "#recipes-#{recipe.id}")
  end

  test "creates a recipe through the form", %{conn: conn, user: user} do
    {:ok, view, _html} = live(conn, ~p"/recipes/new")

    view
    |> form("#recipe-form",
      recipe: %{title: "Pancakes", description: "A stack", servings: 2, prep_minutes: 15}
    )
    |> render_submit()

    [recipe] = Pantry.Recipes.list_recipes(Pantry.Accounts.Scope.for_user(user))
    assert recipe.title == "Pancakes"
    assert_redirect(view, ~p"/recipes/#{recipe.id}")
  end

  test "redirects anonymous visitors" do
    conn = build_conn()
    assert {:error, {:redirect, %{to: "/users/log-in"}}} = live(conn, ~p"/recipes")
  end
end
