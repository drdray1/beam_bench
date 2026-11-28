defmodule Ledger.Hidden.CsvTest do
  use Ledger.DataCase, async: true

  alias Ledger.Accounts.Scope
  alias Ledger.Watchlist

  setup do
    user = Ledger.AccountsFixtures.user_fixture()
    %{scope: Scope.for_user(user)}
  end

  test "imports every row", %{scope: scope} do
    csv = "symbol,notes\nAAPL,core\nMSFT,cloud\n"
    assert {:ok, items} = Watchlist.import_csv(scope, csv)
    assert Enum.map(items, & &1.symbol) == ["AAPL", "MSFT"]
  end

  test "a bad row rolls back", %{scope: scope} do
    csv = "symbol,notes\nAAPL,core\nnot a ticker,nope\n"
    assert {:error, %{row: 3, errors: errors}} = Watchlist.import_csv(scope, csv)
    assert errors.symbol
    assert Watchlist.list_items(scope) == []
  end
end
