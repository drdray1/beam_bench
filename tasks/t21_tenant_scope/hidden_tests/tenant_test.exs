defmodule Pantry.Hidden.TenantTest do
  use PantryWeb.ConnCase, async: true

  test "another user cannot open the recipe" do
    owner = Pantry.AccountsFixtures.user_fixture()
    other = Pantry.AccountsFixtures.user_fixture()
    recipe = Pantry.RecipesFixtures.recipe_fixture(owner, %{title: "Secret stew"})

    assert_raise Ecto.NoResultsError, fn ->
      Pantry.Recipes.get_recipe!(Pantry.Accounts.Scope.for_user(other), recipe.id)
    end

    conn = build_conn() |> log_in_user(other)
    result = live(conn, ~p"/recipes/#{recipe.id}")

    assert match?({:error, {:redirect, %{to: "/recipes"}}}, result) or
             match?({:error, {:live_redirect, %{to: "/recipes"}}}, result)
  end
end
