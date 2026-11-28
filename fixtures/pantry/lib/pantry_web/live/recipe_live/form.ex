defmodule PantryWeb.RecipeLive.Form do
  @moduledoc """
  Create and edit a recipe. Validates on submit.
  """

  use PantryWeb, :live_view

  alias Pantry.Recipes
  alias Pantry.Recipes.Recipe

  @impl true
  def mount(params, _session, socket) do
    {:ok, apply_action(socket, socket.assigns.live_action, params)}
  end

  defp apply_action(socket, :new, _params) do
    recipe = %Recipe{user_id: socket.assigns.current_scope.user.id}

    socket
    |> assign(:page_title, "New recipe")
    |> assign(:recipe, recipe)
    |> assign(:form, to_form(Recipes.change_recipe(recipe)))
  end

  defp apply_action(socket, :edit, %{"id" => id}) do
    recipe = Recipes.get_recipe!(id)

    socket
    |> assign(:page_title, "Edit recipe")
    |> assign(:recipe, recipe)
    |> assign(:form, to_form(Recipes.change_recipe(recipe)))
  end

  @impl true
  def handle_event("save", %{"recipe" => params}, socket) do
    save(socket, socket.assigns.live_action, params)
  end

  defp save(socket, :new, params) do
    case Recipes.create_recipe(socket.assigns.current_scope, params) do
      {:ok, recipe} ->
        {:noreply,
         socket
         |> put_flash(:info, "Recipe saved")
         |> push_navigate(to: ~p"/recipes/#{recipe.id}")}

      {:error, changeset} ->
        {:noreply, assign(socket, form: to_form(changeset))}
    end
  end

  defp save(socket, :edit, params) do
    case Recipes.update_recipe(socket.assigns.recipe, params) do
      {:ok, recipe} ->
        {:noreply,
         socket
         |> put_flash(:info, "Recipe saved")
         |> push_navigate(to: ~p"/recipes/#{recipe.id}")}

      {:error, changeset} ->
        {:noreply, assign(socket, form: to_form(changeset))}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <.header>{@page_title}</.header>
      <.form for={@form} id="recipe-form" phx-submit="save">
        <.input field={@form[:title]} type="text" label="Title" />
        <.input field={@form[:description]} type="textarea" label="Description" />
        <.input field={@form[:servings]} type="number" label="Servings" />
        <.input field={@form[:prep_minutes]} type="number" label="Prep minutes" />
        <.button>Save recipe</.button>
      </.form>
    </Layouts.app>
    """
  end
end
