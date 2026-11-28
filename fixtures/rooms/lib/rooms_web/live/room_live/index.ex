defmodule RoomsWeb.RoomLive.Index do
  @moduledoc """
  Lists rooms and creates a new one.
  """

  use RoomsWeb, :live_view

  alias Rooms.Chat

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:rooms, Chat.list_rooms())
     |> assign(:form, to_form(%{"name" => "", "topic" => ""}, as: :room))}
  end

  @impl true
  def handle_event("save", %{"room" => params}, socket) do
    case Chat.create_room(socket.assigns.current_scope, params) do
      {:ok, room} ->
        {:noreply, push_navigate(socket, to: ~p"/rooms/#{room.id}")}

      {:error, changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <.header>
        Rooms
        <:subtitle>Signed in as {@current_scope.user.email}</:subtitle>
      </.header>

      <.form for={@form} id="room-form" phx-submit="save" class="space-y-3">
        <.input field={@form[:name]} type="text" label="Name" />
        <.input field={@form[:topic]} type="text" label="Topic" />
        <.button>Create room</.button>
      </.form>

      <ul id="rooms" class="space-y-2">
        <li :for={room <- @rooms} id={"room-#{room.id}"}>
          <.link navigate={~p"/rooms/#{room.id}"} class="link">{room.name}</.link>
          <span class="text-sm opacity-70">{room.topic}</span>
        </li>
      </ul>
    </Layouts.app>
    """
  end
end
