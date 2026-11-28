defmodule Rooms.Chat.Room do
  @moduledoc """
  A chat room owned by the user who created it.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @type t :: %__MODULE__{}

  schema "rooms" do
    field :name, :string
    field :topic, :string

    belongs_to :user, Rooms.Accounts.User
    has_many :messages, Rooms.Chat.Message

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(room, attrs) do
    room
    |> cast(attrs, [:name, :topic, :user_id])
    |> validate_required([:name, :user_id])
    |> validate_length(:name, min: 2, max: 80)
    |> foreign_key_constraint(:user_id)
  end
end
