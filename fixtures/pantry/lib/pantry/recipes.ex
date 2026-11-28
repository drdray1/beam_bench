defmodule Pantry.Recipes do
  @moduledoc """
  Recipes, ingredients, and comments.

  Listing is scoped to the current user. `get_recipe!/1` loads by id only;
  callers that need isolation must check `user_id` themselves.
  """

  import Ecto.Query

  alias Pantry.Accounts.Scope
  alias Pantry.Recipes.Comment
  alias Pantry.Recipes.Ingredient
  alias Pantry.Recipes.Recipe
  alias Pantry.Repo

  @doc """
  Lists the current user's recipes, newest first. Archived recipes are hidden.
  """
  @spec list_recipes(Scope.t()) :: [Recipe.t()]
  def list_recipes(%Scope{user: user}) do
    Recipe
    |> where(user_id: ^user.id)
    |> where([r], is_nil(r.archived_at))
    |> order_by(desc: :inserted_at)
    |> Repo.all()
  end

  @doc """
  Loads a recipe by id with ingredients and comments.

  This function does not apply a user scope.
  """
  @spec get_recipe!(integer()) :: Recipe.t()
  def get_recipe!(id) do
    Recipe
    |> Repo.get!(id)
    |> Repo.preload(ingredients: from(i in Ingredient, order_by: i.position), comments: :user)
  end

  @doc """
  Creates a recipe owned by the scope's user.
  """
  @spec create_recipe(Scope.t(), map()) :: {:ok, Recipe.t()} | {:error, Ecto.Changeset.t()}
  def create_recipe(%Scope{user: user}, attrs) do
    %Recipe{user_id: user.id}
    |> Recipe.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Applies `attrs` to a recipe.
  """
  @spec update_recipe(Recipe.t(), map()) :: {:ok, Recipe.t()} | {:error, Ecto.Changeset.t()}
  def update_recipe(%Recipe{} = recipe, attrs) do
    recipe
    |> Recipe.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a recipe and its ingredients.
  """
  @spec delete_recipe(Recipe.t()) :: {:ok, Recipe.t()} | {:error, Ecto.Changeset.t()}
  def delete_recipe(%Recipe{} = recipe) do
    Repo.delete(recipe)
  end

  @doc """
  Returns a changeset for forms.
  """
  @spec change_recipe(Recipe.t(), map()) :: Ecto.Changeset.t()
  def change_recipe(%Recipe{} = recipe, attrs \\ %{}) do
    Recipe.changeset(recipe, attrs)
  end

  @doc """
  Adds an ingredient line to a recipe.
  """
  @spec add_ingredient(Recipe.t(), map()) :: {:ok, Ingredient.t()} | {:error, Ecto.Changeset.t()}
  def add_ingredient(%Recipe{} = recipe, attrs) do
    position = next_position(recipe.id)

    %Ingredient{recipe_id: recipe.id, position: position}
    |> Ingredient.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates an ingredient line.
  """
  @spec update_ingredient(Ingredient.t(), map()) ::
          {:ok, Ingredient.t()} | {:error, Ecto.Changeset.t()}
  def update_ingredient(%Ingredient{} = ingredient, attrs) do
    ingredient
    |> Ingredient.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Removes an ingredient line.
  """
  @spec delete_ingredient(Ingredient.t()) :: {:ok, Ingredient.t()} | {:error, Ecto.Changeset.t()}
  def delete_ingredient(%Ingredient{} = ingredient), do: Repo.delete(ingredient)

  @doc """
  Adds a comment from the scope's user.
  """
  @spec add_comment(Scope.t(), Recipe.t(), map()) ::
          {:ok, Comment.t()} | {:error, Ecto.Changeset.t()}
  def add_comment(%Scope{user: user}, %Recipe{} = recipe, attrs) do
    %Comment{recipe_id: recipe.id, user_id: user.id}
    |> Comment.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Deletes a comment.
  """
  @spec delete_comment(Comment.t()) :: {:ok, Comment.t()} | {:error, Ecto.Changeset.t()}
  def delete_comment(%Comment{} = comment), do: Repo.delete(comment)

  @doc """
  Copies a recipe the user owns, including ingredients. Not wired to the UI.
  """
  @spec duplicate_recipe(Scope.t(), integer()) ::
          {:ok, Recipe.t()} | {:error, Ecto.Changeset.t() | :not_found}
  def duplicate_recipe(%Scope{} = scope, id) do
    case fetch_owned(scope, id) do
      nil ->
        {:error, :not_found}

      recipe ->
        recipe = Repo.preload(recipe, :ingredients)

        Repo.transaction(fn ->
          {:ok, copy} =
            create_recipe(scope, %{
              title: recipe.title <> " (copy)",
              description: recipe.description,
              servings: recipe.servings,
              prep_minutes: recipe.prep_minutes,
              notes: recipe.notes,
              steps: recipe.steps,
              checklist: recipe.checklist,
              equipment: recipe.equipment,
              pairings: recipe.pairings,
              visibility: "private"
            })

          Enum.each(recipe.ingredients, fn ingredient ->
            {:ok, _} =
              add_ingredient(copy, %{
                name: ingredient.name,
                amount: ingredient.amount,
                position: ingredient.position
              })
          end)

          copy
        end)
        |> case do
          {:ok, copy} -> {:ok, copy}
          {:error, reason} -> {:error, reason}
        end
    end
  end

  @doc """
  Soft-archives a recipe the user owns.
  """
  @spec archive_recipe(Scope.t(), integer()) ::
          {:ok, Recipe.t()} | {:error, :not_found | :already_archived | Ecto.Changeset.t()}
  def archive_recipe(%Scope{} = scope, id) do
    case fetch_owned(scope, id) do
      nil ->
        {:error, :not_found}

      %Recipe{archived_at: %DateTime{}} ->
        {:error, :already_archived}

      recipe ->
        update_recipe(recipe, %{archived_at: DateTime.utc_now() |> DateTime.truncate(:second)})
    end
  end

  @doc """
  Restores an archived recipe.
  """
  @spec restore_recipe(Scope.t(), integer()) ::
          {:ok, Recipe.t()} | {:error, :not_found | :not_archived | Ecto.Changeset.t()}
  def restore_recipe(%Scope{} = scope, id) do
    case fetch_owned(scope, id) do
      nil ->
        {:error, :not_found}

      %Recipe{archived_at: nil} ->
        {:error, :not_archived}

      recipe ->
        update_recipe(recipe, %{archived_at: nil})
    end
  end

  @doc """
  Title and description search. A blank query returns the normal list.
  """
  @spec search_recipes(Scope.t(), String.t() | nil) :: [Recipe.t()]
  def search_recipes(%Scope{} = scope, query) do
    term = query |> to_string() |> String.trim()

    if term == "" do
      list_recipes(scope)
    else
      like = "%" <> escape_like(term) <> "%"

      Recipe
      |> where(user_id: ^scope.user.id)
      |> where([r], is_nil(r.archived_at))
      |> where([r], ilike(r.title, ^like) or ilike(r.description, ^like))
      |> order_by(asc: :title)
      |> Repo.all()
    end
  end

  @doc """
  Rough calorie label from the number of ingredient lines.
  """
  @spec nutrition_estimate(Recipe.t()) :: %{calories: non_neg_integer(), label: String.t()}
  def nutrition_estimate(%Recipe{} = recipe) do
    count = length(recipe.ingredients || [])

    cond do
      count == 0 -> %{calories: 0, label: "empty"}
      count < 4 -> %{calories: count * 80, label: "light"}
      count < 8 -> %{calories: count * 95, label: "balanced"}
      true -> %{calories: count * 110, label: "hearty"}
    end
  end

  @doc """
  Marks an owned recipe public when it has a title and is still private.
  """
  @spec publish_recipe(Scope.t(), integer()) ::
          {:ok, Recipe.t()}
          | {:error, :not_found | :already_public | :invalid | Ecto.Changeset.t()}
  def publish_recipe(%Scope{} = scope, id) do
    case fetch_owned(scope, id) do
      nil ->
        {:error, :not_found}

      %Recipe{visibility: "public"} ->
        {:error, :already_public}

      %Recipe{title: title} when title in [nil, ""] ->
        {:error, :invalid}

      recipe ->
        update_recipe(recipe, %{visibility: "public"})
    end
  end

  defp fetch_owned(%Scope{user: user}, id) do
    Repo.one(from r in Recipe, where: r.id == ^id and r.user_id == ^user.id)
  end

  defp next_position(recipe_id) do
    last =
      Repo.one(from i in Ingredient, where: i.recipe_id == ^recipe_id, select: max(i.position))

    (last || 0) + 1
  end

  defp escape_like(term) do
    term
    |> String.replace("\\", "\\\\")
    |> String.replace("%", "\\%")
    |> String.replace("_", "\\_")
  end
end
