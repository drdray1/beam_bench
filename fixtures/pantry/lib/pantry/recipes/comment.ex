defmodule Pantry.Recipes.Comment do
  @moduledoc """
  A short note left on a recipe from the studio.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @type t :: %__MODULE__{}

  schema "recipe_comments" do
    field :body, :string

    belongs_to :recipe, Pantry.Recipes.Recipe
    belongs_to :user, Pantry.Accounts.User

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(comment, attrs) do
    comment
    |> cast(attrs, [:body, :recipe_id, :user_id])
    |> validate_required([:body, :recipe_id, :user_id])
    |> validate_length(:body, min: 1, max: 280)
    |> foreign_key_constraint(:recipe_id)
    |> foreign_key_constraint(:user_id)
  end
end
