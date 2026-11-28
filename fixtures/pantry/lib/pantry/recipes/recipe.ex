defmodule Pantry.Recipes.Recipe do
  @moduledoc """
  A recipe owned by one user.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @type t :: %__MODULE__{}

  schema "recipes" do
    field :title, :string
    field :description, :string
    field :servings, :integer
    field :prep_minutes, :integer
    field :notes, :string
    field :steps, :string
    field :checklist, :string, default: ""
    field :equipment, :string, default: ""
    field :pairings, :string, default: ""
    field :visibility, :string, default: "private"
    field :archived_at, :utc_datetime

    belongs_to :user, Pantry.Accounts.User
    has_many :ingredients, Pantry.Recipes.Ingredient
    has_many :comments, Pantry.Recipes.Comment

    timestamps(type: :utc_datetime)
  end

  @doc """
  Changeset used by the recipe form and context writes.
  """
  def changeset(recipe, attrs) do
    recipe
    |> cast(attrs, [
      :title,
      :description,
      :servings,
      :prep_minutes,
      :notes,
      :steps,
      :checklist,
      :equipment,
      :pairings,
      :visibility,
      :user_id,
      :archived_at
    ])
    |> validate_required([:title, :servings, :user_id])
    |> validate_number(:servings, greater_than: 0)
    |> validate_number(:prep_minutes, greater_than_or_equal_to: 0)
    |> validate_inclusion(:visibility, ~w(private public))
    |> foreign_key_constraint(:user_id)
  end
end
