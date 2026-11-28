defmodule PantryWeb.RecipeLive.Show do
  @moduledoc """
  Read-only recipe page.
  """

  use PantryWeb, :live_view

  alias Pantry.Recipes

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    recipe = Recipes.get_recipe!(id)
    {:ok, assign(socket, :recipe, recipe)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <.header>
        {@recipe.title}
        <:actions>
          <.link navigate={~p"/recipes/#{@recipe.id}/edit"} class="btn btn-primary">Edit</.link>
        </:actions>
      </.header>
      <p id="recipe-description">{@recipe.description}</p>
      <p id="recipe-servings">{@recipe.servings} servings</p>
      <ul id="ingredients">
        <li :for={ingredient <- @recipe.ingredients}>{ingredient.amount} {ingredient.name}</li>
      </ul>
    </Layouts.app>
    """
  end
end
