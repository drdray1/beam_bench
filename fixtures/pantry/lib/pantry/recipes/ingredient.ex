defmodule Pantry.Recipes.Ingredient do
  @moduledoc """
  One line on a recipe.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @type t :: %__MODULE__{}

  schema "ingredients" do
    field :name, :string
    field :amount, :string
    field :position, :integer, default: 0

    belongs_to :recipe, Pantry.Recipes.Recipe

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(ingredient, attrs) do
    ingredient
    |> cast(attrs, [:name, :amount, :position, :recipe_id])
    |> validate_required([:name, :recipe_id])
    |> foreign_key_constraint(:recipe_id)
  end
end
