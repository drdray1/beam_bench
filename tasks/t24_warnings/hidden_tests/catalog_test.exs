defmodule Pantry.Hidden.CatalogTest do
  use ExUnit.Case, async: true

  alias Pantry.Recipes.Catalog
  alias Pantry.Recipes.Recipe

  test "summarize still counts visibility" do
    recipes = [%Recipe{visibility: "public"}, %Recipe{visibility: "private"}]
    assert Catalog.summarize(recipes) == %{public: 1, private: 1}
  end
end
