defmodule PantryWeb.RecipeLive.Index do
  @moduledoc """
  Recipe list. Renders a plain assign, not a stream.
  """

  use PantryWeb, :live_view

  alias Pantry.Recipes

  @impl true
  def mount(_params, _session, socket) do
    scope = socket.assigns.current_scope
    {:ok, assign(socket, :recipes, Recipes.list_recipes(scope))}
  end

  @impl true
  def handle_event("delete", %{"id" => id}, socket) do
    recipe = Recipes.get_recipe!(id)
    {:ok, _} = Recipes.delete_recipe(recipe)

    {:noreply,
     socket
     |> put_flash(:info, "Recipe deleted")
     |> assign(:recipes, Recipes.list_recipes(socket.assigns.current_scope))}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <.header>
        Recipes
        <:subtitle>Signed in as {@current_scope.user.email}</:subtitle>
        <:actions>
          <.link navigate={~p"/recipes/new"} class="btn btn-primary" id="new-recipe">
            New recipe
          </.link>
        </:actions>
      </.header>

      <div id="recipes" class="space-y-3">
        <article :for={recipe <- @recipes} id={"recipes-#{recipe.id}"} class="card bg-base-200 p-4">
          <h2 class="text-base font-semibold">{recipe.title}</h2>
          <p class="text-sm opacity-70">{recipe.description}</p>
          <p class="text-sm">{recipe.servings} servings</p>
          <div class="mt-3 flex gap-2">
            <.link navigate={~p"/recipes/#{recipe.id}"} class="btn btn-sm">Open</.link>
            <.link navigate={~p"/recipes/#{recipe.id}/edit"} class="btn btn-sm">Edit</.link>
            <.link navigate={~p"/recipes/#{recipe.id}/studio"} class="btn btn-sm">Studio</.link>
            <button
              id={"delete-recipe-#{recipe.id}"}
              phx-click="delete"
              phx-value-id={recipe.id}
              data-confirm="Delete this recipe?"
              class="btn btn-sm"
            >
              Delete
            </button>
          </div>
        </article>
        <p :if={@recipes == []} id="recipes-empty">No recipes yet.</p>
      </div>
    </Layouts.app>
    """
  end
end
