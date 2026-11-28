defmodule Pantry.RecipesFixtures do
  @moduledoc """
  Test helpers for recipes.
  """

  alias Pantry.Accounts.Scope
  alias Pantry.Recipes

  def recipe_fixture(user, attrs \\ %{}) do
    attrs =
      Enum.into(attrs, %{
        title: "Tomato soup",
        description: "A weeknight pot of soup",
        servings: 4,
        prep_minutes: 20
      })

    {:ok, recipe} = Recipes.create_recipe(Scope.for_user(user), attrs)
    recipe
  end
end
