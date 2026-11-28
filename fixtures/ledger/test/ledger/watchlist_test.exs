defmodule Ledger.WatchlistTest do
  use Ledger.DataCase, async: true

  alias Ledger.Accounts.Scope
  alias Ledger.Market.Stub
  alias Ledger.Watchlist

  setup do
    user = Ledger.AccountsFixtures.user_fixture()
    %{scope: Scope.for_user(user)}
  end

  test "adds, lists, and removes a symbol", %{scope: scope} do
    assert {:ok, item} = Watchlist.add_item(scope, %{symbol: "aapl"})
    assert item.symbol == "AAPL"
    assert Enum.map(Watchlist.list_items(scope), & &1.id) == [item.id]
    assert {:ok, _} = Watchlist.delete_item(scope, item.id)
    assert Watchlist.list_items(scope) == []
  end

  test "stub quotes a known symbol" do
    assert {:ok, [%{symbol: "AAPL", price: "188.00"}]} = Stub.quotes(["AAPL"])
    assert {:error, :unavailable} = Stub.quotes(["BROKEN"])
  end
end
