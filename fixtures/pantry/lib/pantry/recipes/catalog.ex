defmodule Pantry.Recipes.Catalog do
  @moduledoc """
  Groups recipes for the kitchen index.
  """

  alias Pantry.Recipes.Recipe

  @doc """
  Counts private and public recipes.
  """
  @spec summarize([Recipe.t()]) :: %{private: non_neg_integer(), public: non_neg_integer()}
  def summarize(recipes) when is_list(recipes) do
    Enum.reduce(recipes, %{private: 0, public: 0}, fn
      %Recipe{visibility: "public"}, acc -> Map.update!(acc, :public, &(&1 + 1))
      %Recipe{}, acc -> Map.update!(acc, :private, &(&1 + 1))
    end)
  end
end
