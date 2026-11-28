defmodule RoomsWeb.RoomLive.Show do
  @moduledoc """
  A room transcript. New messages update this view only.
  """

  use RoomsWeb, :live_view

  alias Rooms.Chat

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    room = Chat.get_room!(id)

    {:ok,
     socket
     |> assign(:room, room)
     |> assign(:messages, Chat.list_messages(room))
     |> assign(:form, to_form(%{"body" => ""}, as: :message))}
  end

  @impl true
  def handle_event("send", %{"message" => params}, socket) do
    case Chat.send_message(socket.assigns.current_scope, socket.assigns.room, params) do
      {:ok, message} ->
        {:noreply,
         socket
         |> assign(:messages, socket.assigns.messages ++ [message])
         |> assign(:form, to_form(%{"body" => ""}, as: :message))}

      {:error, changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <.header>
        {@room.name}
        <:subtitle>{@room.topic}</:subtitle>
      </.header>

      <div id="messages" class="space-y-2">
        <article :for={message <- @messages} id={"message-#{message.id}"}>
          <span class="font-medium">{message.user.email}</span>
          <p>{message.body}</p>
        </article>
        <p :if={@messages == []} id="messages-empty">No messages yet.</p>
      </div>

      <.form for={@form} id="message-form" phx-submit="send">
        <.input field={@form[:body]} type="text" label="Message" />
        <.button>Send</.button>
      </.form>
    </Layouts.app>
    """
  end
end
