defmodule LedgerWeb.Hidden.ResearchAsyncTest do
  use LedgerWeb.ConnCase, async: true

  setup :register_and_log_in_user

  test "start_async produces the brief", %{conn: conn} do
    source = File.read!("lib/ledger_web/live/research_live.ex")
    refute source =~ "Task.start("
    assert source =~ "start_async"
    assert source =~ "handle_async"

    {:ok, view, _html} = live(conn, ~p"/research")
    view |> element("#run-research") |> render_click()
    assert render_async(view) =~ "alpha beta gamma"
  end
end
