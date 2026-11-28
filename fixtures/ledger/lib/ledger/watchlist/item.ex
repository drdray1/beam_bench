defmodule Ledger.Watchlist.Item do
  @moduledoc """
  A symbol on a user's watchlist.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @type t :: %__MODULE__{}

  schema "watchlist_items" do
    field :symbol, :string
    field :notes, :string
    field :position, :integer, default: 0

    belongs_to :user, Ledger.Accounts.User

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(item, attrs) do
    item
    |> cast(attrs, [:symbol, :notes, :position, :user_id])
    |> update_change(:symbol, &normalize/1)
    |> validate_required([:symbol, :user_id])
    |> validate_format(:symbol, ~r/^[A-Z][A-Z0-9.]{0,9}$/, message: "must be a ticker")
    |> foreign_key_constraint(:user_id)
  end

  defp normalize(nil), do: nil

  defp normalize(symbol) do
    symbol |> String.trim() |> String.upcase()
  end
end
