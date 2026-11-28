defmodule Rooms.Chat do
  @moduledoc """
  Rooms and messages.

  `send_message/3` persists a message and returns it. Broadcasting to other
  LiveViews is intentionally not done here yet.
  """

  import Ecto.Query

  alias Rooms.Accounts.Scope
  alias Rooms.Chat.Message
  alias Rooms.Chat.Room
  alias Rooms.Repo

  @doc """
  Lists every room, newest first.
  """
  @spec list_rooms() :: [Room.t()]
  def list_rooms do
    Repo.all(from r in Room, order_by: [desc: r.inserted_at])
  end

  @doc """
  Creates a room owned by the scope's user.
  """
  @spec create_room(Scope.t(), map()) :: {:ok, Room.t()} | {:error, Ecto.Changeset.t()}
  def create_room(%Scope{user: user}, attrs) do
    %Room{user_id: user.id}
    |> Room.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Loads a room.
  """
  @spec get_room!(integer()) :: Room.t()
  def get_room!(id), do: Repo.get!(Room, id)

  @doc """
  Messages in a room, oldest first.
  """
  @spec list_messages(Room.t()) :: [Message.t()]
  def list_messages(%Room{} = room) do
    Repo.all(
      from m in Message, where: m.room_id == ^room.id, order_by: [asc: m.id], preload: [:user]
    )
  end

  @doc """
  Stores a message from the scope's user. Does not broadcast.
  """
  @spec send_message(Scope.t(), Room.t(), map()) ::
          {:ok, Message.t()} | {:error, Ecto.Changeset.t()}
  def send_message(%Scope{user: user}, %Room{} = room, attrs) do
    %Message{room_id: room.id, user_id: user.id}
    |> Message.changeset(attrs)
    |> Repo.insert()
    |> case do
      {:ok, message} -> {:ok, Repo.preload(message, :user)}
      other -> other
    end
  end

  @doc """
  PubSub topic for a room. LiveViews that subscribe use this name.
  """
  @spec topic(Room.t() | integer()) :: String.t()
  def topic(%Room{id: id}), do: topic(id)
  def topic(id) when is_integer(id), do: "room:#{id}"
end
