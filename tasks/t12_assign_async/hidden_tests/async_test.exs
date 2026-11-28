defmodule LedgerWeb.Hidden.AsyncTest do
  use LedgerWeb.ConnCase, async: true

  setup :register_and_log_in_user

  test "shows loading then the price", %{conn: conn, user: user} do
    {:ok, _} = Ledger.Watchlist.add_item(Ledger.Accounts.Scope.for_user(user), %{symbol: "AAPL"})
    {:ok, view, html} = live(conn, ~p"/watchlist")
    assert html =~ "Loading"
    html = render_async(view)
    assert html =~ "188.00"
  end

  test "shows the failure slot", %{conn: conn, user: user} do
    {:ok, _} = Ledger.Watchlist.add_item(Ledger.Accounts.Scope.for_user(user), %{symbol: "BROKEN"})
    {:ok, view, _html} = live(conn, ~p"/watchlist")
    html = render_async(view)
    assert html =~ "unavailable"
  end
end
