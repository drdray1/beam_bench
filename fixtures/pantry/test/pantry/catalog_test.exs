defmodule Pantry.CatalogTest do
  use Pantry.DataCase, async: true

  alias Pantry.Recipes.Catalog
  alias Pantry.Recipes.Recipe

  test "summarize counts visibility" do
    recipes = [
      %Recipe{visibility: "public"},
      %Recipe{visibility: "private"},
      %Recipe{visibility: "public"}
    ]

    assert Catalog.summarize(recipes) == %{public: 2, private: 1}
  end
end
