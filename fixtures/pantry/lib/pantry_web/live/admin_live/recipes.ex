defmodule PantryWeb.AdminLive.Recipes do
  @moduledoc """
  Kitchen moderation. Any signed-in user can open this page today.
  """

  use PantryWeb, :live_view

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, :page_title, "Moderation")}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <.header>Moderation</.header>
      <p id="moderation-copy">Review recipes across the kitchen.</p>
    </Layouts.app>
    """
  end
end
