defmodule Pantry.RecipesTest do
  use Pantry.DataCase, async: true

  alias Pantry.Accounts.Scope
  alias Pantry.Recipes

  setup do
    user = Pantry.AccountsFixtures.user_fixture()
    %{user: user, scope: Scope.for_user(user)}
  end

  test "creates, lists, updates, and deletes a recipe", %{scope: scope} do
    assert {:ok, recipe} =
             Recipes.create_recipe(scope, %{title: "Chili", servings: 6, description: "Spicy"})

    assert Recipes.list_recipes(scope) |> Enum.map(& &1.id) == [recipe.id]

    assert {:ok, updated} = Recipes.update_recipe(recipe, %{title: "Weeknight chili"})
    assert updated.title == "Weeknight chili"

    loaded = Recipes.get_recipe!(recipe.id)
    assert loaded.title == "Weeknight chili"

    assert {:ok, _} = Recipes.delete_recipe(loaded)
    assert Recipes.list_recipes(scope) == []
  end

  test "adds an ingredient", %{scope: scope} do
    {:ok, recipe} = Recipes.create_recipe(scope, %{title: "Chili", servings: 4})
    assert {:ok, ingredient} = Recipes.add_ingredient(recipe, %{name: "Beans", amount: "2 cans"})
    loaded = Recipes.get_recipe!(recipe.id)
    assert Enum.map(loaded.ingredients, & &1.id) == [ingredient.id]
  end

  test "does not list another user's recipes", %{scope: scope} do
    other = Pantry.AccountsFixtures.user_fixture()
    {:ok, _} = Recipes.create_recipe(Scope.for_user(other), %{title: "Secret", servings: 1})
    {:ok, mine} = Recipes.create_recipe(scope, %{title: "Mine", servings: 1})
    assert Enum.map(Recipes.list_recipes(scope), & &1.id) == [mine.id]
  end
end
