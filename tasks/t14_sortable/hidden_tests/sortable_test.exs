defmodule LedgerWeb.Hidden.SortableTest do
  use LedgerWeb.ConnCase, async: true

  setup :register_and_log_in_user

  test "reorder persists positions", %{conn: conn, user: user} do
    scope = Ledger.Accounts.Scope.for_user(user)
    {:ok, first} = Ledger.Watchlist.add_item(scope, %{symbol: "AAPL"})
    {:ok, second} = Ledger.Watchlist.add_item(scope, %{symbol: "MSFT"})
    {:ok, view, _html} = live(conn, ~p"/watchlist")
    assert has_element?(view, "#positions[phx-hook=Sortable]")
    assert File.read!("assets/js/app.js") =~ "Sortable"
    render_hook(view, "reorder", %{"ids" => [second.id, first.id]})
    positions = Ledger.Watchlist.list_items(scope) |> Enum.map(& &1.symbol)
    assert positions == ["MSFT", "AAPL"]
  end
end
