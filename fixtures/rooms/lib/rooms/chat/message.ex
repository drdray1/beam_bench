defmodule Rooms.Chat.Message do
  @moduledoc """
  A single chat message.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @type t :: %__MODULE__{}

  schema "messages" do
    field :body, :string

    belongs_to :room, Rooms.Chat.Room
    belongs_to :user, Rooms.Accounts.User

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(message, attrs) do
    message
    |> cast(attrs, [:body, :room_id, :user_id])
    |> validate_required([:body, :room_id, :user_id])
    |> validate_length(:body, min: 1, max: 1000)
    |> foreign_key_constraint(:room_id)
    |> foreign_key_constraint(:user_id)
  end
end
