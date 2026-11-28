defmodule Ledger.Watchlist do
  @moduledoc """
  A user's ordered list of symbols.
  """

  import Ecto.Query

  alias Ledger.Accounts.Scope
  alias Ledger.Repo
  alias Ledger.Watchlist.Item

  @doc """
  Items for the scope, ordered by position.
  """
  @spec list_items(Scope.t()) :: [Item.t()]
  def list_items(%Scope{user: user}) do
    Repo.all(from i in Item, where: i.user_id == ^user.id, order_by: [asc: i.position, asc: i.id])
  end

  @doc """
  Adds a symbol at the end of the list.
  """
  @spec add_item(Scope.t(), map()) :: {:ok, Item.t()} | {:error, Ecto.Changeset.t()}
  def add_item(%Scope{user: user}, attrs) do
    %Item{user_id: user.id, position: next_position(user.id)}
    |> Item.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Removes an item the user owns.
  """
  @spec delete_item(Scope.t(), integer()) :: {:ok, Item.t()} | {:error, :not_found}
  def delete_item(%Scope{user: user}, id) do
    case Repo.get(Item, id) do
      %Item{user_id: owner_id} = item when owner_id == user.id -> Repo.delete(item)
      %Item{} -> {:error, :not_found}
      nil -> {:error, :not_found}
    end
  end

  @doc """
  Persists a new order. `ids` is the full ordered list of item ids.
  """
  @spec reorder(Scope.t(), [integer() | String.t()]) :: :ok | {:error, :not_found}
  def reorder(%Scope{user: user}, ids) do
    Repo.transaction(fn ->
      Enum.with_index(ids, 1)
      |> Enum.each(fn {id, position} ->
        item = Repo.get(Item, id)

        cond do
          item && item.user_id == user.id ->
            item |> Ecto.Changeset.change(position: position) |> Repo.update!()

          true ->
            Repo.rollback(:not_found)
        end
      end)
    end)
    |> case do
      {:ok, _} -> :ok
      {:error, reason} -> {:error, reason}
    end
  end

  defp next_position(user_id) do
    last =
      Repo.one(from i in Item, where: i.user_id == ^user_id, select: max(i.position)) || 0

    last + 1
  end
end
