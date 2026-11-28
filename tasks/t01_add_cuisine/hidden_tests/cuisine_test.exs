defmodule Pantry.Hidden.CuisineTest do
  use Pantry.DataCase, async: true

  alias Pantry.Accounts.Scope
  alias Pantry.Recipes

  test "cuisine is required on create and stored" do
    user = Pantry.AccountsFixtures.user_fixture()
    scope = Scope.for_user(user)

    assert {:error, changeset} =
             Recipes.create_recipe(scope, %{title: "Soup", servings: 2})

    assert "can't be blank" in errors_on(changeset).cuisine

    assert {:ok, recipe} =
             Recipes.create_recipe(scope, %{
               title: "Soup",
               servings: 2,
               cuisine: "Thai"
             })

    assert recipe.cuisine == "Thai"
  end
end
