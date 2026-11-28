defmodule LedgerWeb.WatchlistLiveTest do
  use LedgerWeb.ConnCase, async: true

  alias Ledger.Accounts.Scope

  setup :register_and_log_in_user

  test "adds a symbol and shows the stubbed price", %{conn: conn, user: user} do
    {:ok, _} = Ledger.Watchlist.add_item(Scope.for_user(user), %{symbol: "AAPL"})
    {:ok, view, html} = live(conn, ~p"/watchlist")
    html = if html =~ "Loading", do: render_async(view), else: html
    assert html =~ "AAPL"
    assert html =~ "188.00"
  end

  test "adds a symbol through the form", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/watchlist")
    view |> form("#item-form", item: %{symbol: "msft"}) |> render_submit()
    assert render(view) =~ "MSFT"
    assert render(view) =~ "420.00"
  end
end
